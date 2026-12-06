# backend/app/routes/admin.py
import csv
import io
import re
from datetime import timedelta
from flask import Blueprint, Response, g, jsonify, request
from ..models.usuario import db, Usuario, Rol
from ..models.catalogo import CategoriaCalidad
from ..models.entrenamiento import ModeloIA
from ..models.inspeccion import Inspeccion
from ..models.soporte import Reporte
from ..utils.auth import fijar_password, token_requerido, usuario_json
from ..utils.inspecciones import (
    NIVEL_PRIMERA, NIVEL_TERCERA, conteo_por_nivel, distribucion, inspeccion_json,
)
from ..utils.tiempo import a_local, ahora, fecha_corta, hoy, iso, parsear_fecha, rango_dias, etiqueta_dia, hora_local

admin_bp = Blueprint('admin', __name__, url_prefix='/api/admin')

DIAS_DISTRIBUCION = 7
LONGITUD_MINIMA_PASSWORD = 6
CORREO_VALIDO = re.compile(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')

# periodo -> (nombre del reporte, días hacia atrás incluyendo hoy)
PERIODOS = {
    'hoy': ('Reporte diario', 1),
    'semana': ('Reporte semanal', 7),
    'mes': ('Reporte mensual', 30),
}


def _inspecciones_entre(desde, hasta):
    inicio, fin = rango_dias(desde, hasta)
    return Inspeccion.query.filter(Inspeccion.fecha_escaneo >= inicio, Inspeccion.fecha_escaneo < fin)


# ==========================================
# DASHBOARD
# ==========================================

@admin_bp.route('/dashboard', methods=['GET'])
@token_requerido('Administrador')
def get_dashboard_data():
    dia = hoy()
    conteo_hoy = conteo_por_nivel(_inspecciones_entre(dia, dia))
    resumen_hoy = distribucion(conteo_hoy)

    desde = dia - timedelta(days=DIAS_DISTRIBUCION - 1)
    conteo_semana = conteo_por_nivel(_inspecciones_entre(desde, dia))

    recientes = Inspeccion.query.order_by(Inspeccion.fecha_escaneo.desc()).limit(5).all()

    modelo = ModeloIA.query.filter_by(activo=True).order_by(ModeloIA.id.desc()).first()

    # Estructura que consume admin_dashboard_screen.dart
    return jsonify({
        "resumen": {
            "inspecciones_hoy": resumen_hoy["total"],
            "aprobacion_porcentaje": resumen_hoy["primera_porcentaje"],
            "alertas_activas": conteo_hoy.get(NIVEL_TERCERA, 0),
            "total_usuarios": Usuario.query.count(),
        },
        "distribucion": distribucion(conteo_semana),
        "historial_reciente": [inspeccion_json(i) for i in recientes],
        "modelo_activo": modelo.version if modelo else None,
    }), 200


# ==========================================
# USUARIOS Y ROLES
# ==========================================

@admin_bp.route('/usuarios', methods=['GET'])
@token_requerido('Administrador')
def listar_usuarios():
    usuarios = Usuario.query.order_by(Usuario.nombre).all()
    roles = Rol.query.order_by(Rol.id).all()
    return jsonify({
        "usuarios": [usuario_json(u) for u in usuarios],
        "roles": [{"id": r.id, "nombre": r.nombre} for r in roles],
    }), 200


@admin_bp.route('/usuarios', methods=['POST'])
@token_requerido('Administrador')
def crear_usuario():
    data = request.get_json(silent=True) or {}
    nombre = (data.get('nombre') or '').strip()
    correo = (data.get('correo') or '').strip().lower()
    password = data.get('password') or ''
    rol_id = data.get('rol_id')

    if not nombre or not correo or not password or not rol_id:
        return jsonify({"error": "Nombre, correo, contraseña y rol son obligatorios"}), 400
    if not CORREO_VALIDO.match(correo):
        return jsonify({"error": "El correo no es válido"}), 400
    if len(password) < LONGITUD_MINIMA_PASSWORD:
        return jsonify({"error": f"La contraseña debe tener al menos {LONGITUD_MINIMA_PASSWORD} caracteres"}), 400
    if db.session.get(Rol, rol_id) is None:
        return jsonify({"error": "El rol no existe"}), 400
    if Usuario.query.filter(db.func.lower(Usuario.correo) == correo).first():
        return jsonify({"error": "Ya existe un usuario con ese correo"}), 409

    usuario = Usuario(nombre=nombre, correo=correo, rol_id=rol_id, activo=True)
    fijar_password(usuario, password)
    db.session.add(usuario)
    db.session.commit()
    return jsonify({"usuario": usuario_json(usuario)}), 201


@admin_bp.route('/usuarios/<int:usuario_id>', methods=['PATCH'])
@token_requerido('Administrador')
def actualizar_usuario(usuario_id):
    usuario = db.session.get(Usuario, usuario_id)
    if usuario is None:
        return jsonify({"error": "El usuario no existe"}), 404

    data = request.get_json(silent=True) or {}
    if 'activo' in data:
        if usuario.id == g.usuario.id and not data['activo']:
            return jsonify({"error": "No puedes desactivar tu propio usuario"}), 400
        usuario.activo = bool(data['activo'])
    if 'rol_id' in data:
        # La app puede mandar el rol como número o como texto ("1")
        rol_id = int(data['rol_id']) if str(data['rol_id']).isdigit() else None
        if rol_id is None or db.session.get(Rol, rol_id) is None:
            return jsonify({"error": "El rol no existe"}), 400
        if usuario.id == g.usuario.id and rol_id != usuario.rol_id:
            return jsonify({"error": "No puedes cambiar tu propio rol"}), 400
        usuario.rol_id = rol_id

    db.session.commit()
    return jsonify({"usuario": usuario_json(usuario)}), 200


# ==========================================
# REPORTES
# ==========================================

def _periodo_desde_peticion(fuente):
    """Devuelve (periodo, desde, hasta) o un mensaje de error."""
    periodo = fuente.get('periodo') or 'semana'
    dia = hoy()
    if periodo in PERIODOS:
        return periodo, dia - timedelta(days=PERIODOS[periodo][1] - 1), dia
    if periodo == 'personalizado':
        desde = parsear_fecha(fuente.get('desde'))
        hasta = parsear_fecha(fuente.get('hasta'))
        if desde is None or hasta is None:
            return "Indica las fechas 'desde' y 'hasta' (AAAA-MM-DD)"
        if desde > hasta:
            return "La fecha inicial no puede ser posterior a la final"
        if (hasta - desde).days > 366:
            return "El periodo no puede superar un año"
        return periodo, desde, hasta
    return "Periodo no válido"


@admin_bp.route('/reportes/resumen', methods=['GET'])
@token_requerido('Administrador')
def resumen_reportes():
    periodo = _periodo_desde_peticion(request.args)
    if isinstance(periodo, str):
        return jsonify({"error": periodo}), 400
    nombre_periodo, desde, hasta = periodo

    inspecciones = (
        _inspecciones_entre(desde, hasta)
        .join(CategoriaCalidad, Inspeccion.categoria_ia_id == CategoriaCalidad.id)
        .with_entities(Inspeccion.fecha_escaneo, CategoriaCalidad.nivel)
        .all()
    )

    # Tendencia: % de primera calidad por hora (hoy) o por día (resto de periodos)
    por_hora = desde == hasta
    grupos = {}
    for fecha, nivel in inspecciones:
        local = a_local(fecha)
        clave = local.hour if por_hora else local.date()
        total, primera = grupos.get(clave, (0, 0))
        grupos[clave] = (total + 1, primera + (1 if nivel == NIVEL_PRIMERA else 0))

    if por_hora:
        claves = sorted(grupos)
        etiquetas = {h: f"{h:02d}:00" for h in claves}
    else:
        claves = [desde + timedelta(days=d) for d in range((hasta - desde).days + 1)]
        etiquetas = {d: fecha_corta(d) for d in claves}

    tendencia = []
    for clave in claves:
        total, primera = grupos.get(clave, (0, 0))
        tendencia.append({
            "etiqueta": etiquetas[clave],
            "total": total,
            # Sin inspecciones ese día no hay porcentaje (la gráfica salta el punto)
            "porcentaje_primera": round(primera * 100 / total) if total else None,
        })

    conteos = {}
    for _, nivel in inspecciones:
        conteos[nivel] = conteos.get(nivel, 0) + 1

    return jsonify({
        "periodo": nombre_periodo,
        "desde": desde.isoformat(),
        "hasta": hasta.isoformat(),
        "tendencia": tendencia,
        "resumen": distribucion(conteos),
    }), 200


def _reporte_json(reporte):
    autor = db.session.get(Usuario, reporte.generado_por)
    desde, hasta = reporte.fecha_desde, reporte.fecha_hasta
    rango = fecha_corta(desde) if desde == hasta else f"{fecha_corta(desde)} - {fecha_corta(hasta)}"
    return {
        "id": reporte.id,
        "tipo": reporte.tipo,
        "rango": rango,
        "desde": desde.isoformat(),
        "hasta": hasta.isoformat(),
        "generado_por": autor.nombre if autor else None,
        "fecha": iso(reporte.created_at),
        "dia": etiqueta_dia(reporte.created_at),
        "hora": hora_local(reporte.created_at),
        "archivo_url": reporte.archivo_url,
    }


@admin_bp.route('/reportes', methods=['GET'])
@token_requerido('Administrador')
def listar_reportes():
    reportes = Reporte.query.order_by(Reporte.created_at.desc()).limit(50).all()
    return jsonify({"reportes": [_reporte_json(r) for r in reportes]}), 200


@admin_bp.route('/reportes', methods=['POST'])
@token_requerido('Administrador')
def generar_reporte():
    periodo = _periodo_desde_peticion(request.get_json(silent=True) or {})
    if isinstance(periodo, str):
        return jsonify({"error": periodo}), 400
    nombre_periodo, desde, hasta = periodo

    tipo = PERIODOS[nombre_periodo][0] if nombre_periodo in PERIODOS else 'Reporte personalizado'
    reporte = Reporte(generado_por=g.usuario.id, tipo=tipo, fecha_desde=desde, fecha_hasta=hasta)
    db.session.add(reporte)
    db.session.flush()
    # El CSV se arma al descargarlo, siempre con los datos guardados del periodo
    reporte.archivo_url = f"/api/admin/reportes/{reporte.id}/archivo"
    db.session.commit()
    return jsonify({"reporte": _reporte_json(reporte)}), 201


@admin_bp.route('/reportes/<int:reporte_id>/archivo', methods=['GET'])
@token_requerido('Administrador')
def descargar_reporte(reporte_id):
    reporte = db.session.get(Reporte, reporte_id)
    if reporte is None:
        return jsonify({"error": "El reporte no existe"}), 404

    inspecciones = (
        _inspecciones_entre(reporte.fecha_desde, reporte.fecha_hasta)
        .order_by(Inspeccion.fecha_escaneo).all()
    )

    salida = io.StringIO()
    escritor = csv.writer(salida)
    escritor.writerow(['ID', 'Fecha', 'Hora', 'Producto', 'Línea', 'Operario',
                       'Categoría IA', 'Confianza (%)', 'Estado'])
    for inspeccion in inspecciones:
        datos = inspeccion_json(inspeccion)
        local = a_local(inspeccion.fecha_escaneo)
        escritor.writerow([
            datos['id'], local.date().isoformat(), datos['hora'], datos['producto'], datos['linea'],
            datos['operario'], (datos['categoria'] or {}).get('nombre', ''), datos['confianza'], datos['estado'],
        ])

    nombre = f"veridex_reporte_{reporte.fecha_desde.isoformat()}_{reporte.fecha_hasta.isoformat()}.csv"
    # BOM para que Excel abra bien las tildes
    return Response(
        '﻿' + salida.getvalue(),
        mimetype='text/csv',
        headers={"Content-Disposition": f"attachment; filename={nombre}"},
    )
