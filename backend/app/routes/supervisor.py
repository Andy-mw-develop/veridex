# backend/app/routes/supervisor.py
from flask import Blueprint, g, jsonify, request
from ..models.usuario import db, Usuario
from ..models.catalogo import CategoriaCalidad, Producto
from ..models.inspeccion import Inspeccion
from ..models.revision import Correccion, Validacion
from ..utils.auth import token_requerido
from ..utils.inspecciones import TIPOS_ERROR, conteo_por_nivel, distribucion, inspeccion_json, notificar
from ..utils.tiempo import hoy, rango_dias

supervisor_bp = Blueprint('supervisor', __name__, url_prefix='/api/supervisor')

RESULTADOS = ('validado', 'rechazado')


def _pendientes():
    # Pendiente = el operario ya revisó el veredicto (trigger trg_correccion_pendiente)
    return Inspeccion.query.filter_by(estado='pendiente').order_by(Inspeccion.fecha_escaneo.desc())


@supervisor_bp.route('/dashboard', methods=['GET'])
@token_requerido('Supervisor')
def dashboard():
    dia = hoy()
    inicio, fin = rango_dias(dia, dia)

    validaciones_hoy = Validacion.query.filter(Validacion.fecha >= inicio, Validacion.fecha < fin)
    inspecciones_hoy = Inspeccion.query.filter(Inspeccion.fecha_escaneo >= inicio, Inspeccion.fecha_escaneo < fin)

    return jsonify({
        "resumen": {
            "por_validar": _pendientes().count(),
            "validadas_hoy": validaciones_hoy.filter(Validacion.resultado == 'validado').count(),
            "rechazadas_hoy": validaciones_hoy.filter(Validacion.resultado == 'rechazado').count(),
        },
        "distribucion": distribucion(conteo_por_nivel(inspecciones_hoy)),
        "pendientes": [inspeccion_json(i) for i in _pendientes().limit(5).all()],
    }), 200


@supervisor_bp.route('/pendientes', methods=['GET'])
@token_requerido('Supervisor')
def pendientes():
    return jsonify({"inspecciones": [inspeccion_json(i) for i in _pendientes().limit(100).all()]}), 200


@supervisor_bp.route('/historial', methods=['GET'])
@token_requerido('Supervisor')
def historial():
    """Errores de la IA reportados por los operarios (correcciones con ia_correcta = false)."""
    consulta = (
        db.session.query(Correccion, Inspeccion)
        .join(Inspeccion, Correccion.inspeccion_id == Inspeccion.id)
        .filter(Correccion.ia_correcta.is_(False))
    )

    nivel = request.args.get('nivel', type=int)
    if nivel:
        consulta = consulta.join(CategoriaCalidad, Inspeccion.categoria_ia_id == CategoriaCalidad.id) \
            .filter(CategoriaCalidad.nivel == nivel)

    texto = (request.args.get('q') or '').strip()
    if texto:
        patron = f"%{texto}%"
        consulta = (
            consulta.join(Producto, Inspeccion.producto_id == Producto.id)
            .join(Usuario, Inspeccion.operario_id == Usuario.id)
            .filter(db.or_(Producto.nombre.ilike(patron), Usuario.nombre.ilike(patron)))
        )

    filas = consulta.order_by(Correccion.fecha.desc()).limit(100).all()
    errores = []
    for correccion, inspeccion in filas:
        datos = inspeccion_json(inspeccion)
        datos["tipo_error"] = correccion.tipo_error
        datos["tipo_error_texto"] = TIPOS_ERROR.get(correccion.tipo_error, correccion.tipo_error)
        errores.append(datos)
    return jsonify({"errores": errores}), 200


@supervisor_bp.route('/inspecciones/<int:inspeccion_id>/validacion', methods=['POST'])
@token_requerido('Supervisor')
def validar(inspeccion_id):
    inspeccion = db.session.get(Inspeccion, inspeccion_id)
    if inspeccion is None:
        return jsonify({"error": "La inspección no existe"}), 404
    if inspeccion.estado != 'pendiente':
        return jsonify({"error": "Esta prueba ya no está pendiente de validación"}), 409

    data = request.get_json(silent=True) or {}
    resultado = data.get('resultado')
    if resultado not in RESULTADOS:
        return jsonify({"error": "El resultado debe ser 'validado' o 'rechazado'"}), 400

    categoria = db.session.get(CategoriaCalidad, data.get('categoria_final_id') or 0)
    if categoria is None:
        return jsonify({"error": "Selecciona la clasificación final"}), 400

    # El trigger trg_validacion_estado copia el resultado al estado de la inspección
    db.session.add(Validacion(
        inspeccion_id=inspeccion.id,
        supervisor_id=g.usuario.id,
        categoria_final_id=categoria.id,
        resultado=resultado,
        comentario=(data.get('comentario') or '').strip() or None,
    ))
    producto = db.session.get(Producto, inspeccion.producto_id)
    notificar([inspeccion.operario_id], resultado,
              f"El supervisor {'validó' if resultado == 'validado' else 'rechazó'} la inspección de "
              f"{producto.nombre if producto else 'un producto'} como {categoria.nombre}", inspeccion.id)
    db.session.commit()

    db.session.refresh(inspeccion)
    return jsonify({"inspeccion": inspeccion_json(inspeccion, detalle=True)}), 201
