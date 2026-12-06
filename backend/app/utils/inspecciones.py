# app/utils/inspecciones.py
# Convierte inspecciones a JSON con los mismos campos para todas las pantallas.
from ..models.usuario import db, Rol, Usuario
from ..models.catalogo import CategoriaCalidad, LineaProduccion, Producto, TipoDefecto
from ..models.inspeccion import Inspeccion, InspeccionDefecto
from ..models.revision import Correccion, Validacion
from ..models.soporte import Notificacion
from .tiempo import etiqueta_dia, hora_local, iso

# Valores permitidos por el CHECK de la tabla correcciones -> texto para la app
TIPOS_ERROR = {
    'deberia_ser_primera': 'Debería ser Primera calidad',
    'deberia_ser_tercera': 'Debería ser Tercera calidad',
    'no_detecto_defecto': 'No detectó el defecto real',
    'falso_positivo': 'Falso positivo (no hay defecto)',
}

# Nivel de CategoriaCalidad: 1 = Primera, 2 = Segunda, 3 = Tercera (ver seed.py)
NIVEL_PRIMERA = 1
NIVEL_SEGUNDA = 2
NIVEL_TERCERA = 3


def categoria_json(categoria_id):
    categoria = db.session.get(CategoriaCalidad, categoria_id) if categoria_id else None
    if categoria is None:
        return None
    return {"id": categoria.id, "nombre": categoria.nombre, "nivel": categoria.nivel, "color": categoria.color}


def inspeccion_json(inspeccion, detalle=False):
    producto = db.session.get(Producto, inspeccion.producto_id)
    linea = db.session.get(LineaProduccion, inspeccion.linea_id) if inspeccion.linea_id else None
    operario = db.session.get(Usuario, inspeccion.operario_id)

    datos = {
        "id": inspeccion.id,
        "producto": producto.nombre if producto else "Producto desconocido",
        "linea": linea.nombre if linea else "Sin línea",
        "operario": operario.nombre if operario else "Operario desconocido",
        "categoria": categoria_json(inspeccion.categoria_ia_id),
        "confianza": round(float(inspeccion.confianza or 0) * 100),
        "estado": inspeccion.estado,
        "fecha": iso(inspeccion.fecha_escaneo),
        "hora": hora_local(inspeccion.fecha_escaneo),
        "dia": etiqueta_dia(inspeccion.fecha_escaneo),
        "imagen_url": inspeccion.imagen_url,
    }

    if detalle:
        defectos = (
            db.session.query(InspeccionDefecto, TipoDefecto)
            .join(TipoDefecto, InspeccionDefecto.tipo_defecto_id == TipoDefecto.id)
            .filter(InspeccionDefecto.inspeccion_id == inspeccion.id)
            .order_by(InspeccionDefecto.confianza.desc())
            .all()
        )
        datos["defectos"] = [
            {"nombre": tipo.nombre, "confianza": round(float(defecto.confianza or 0) * 100)}
            for defecto, tipo in defectos
        ]

        correccion = (
            Correccion.query.filter_by(inspeccion_id=inspeccion.id)
            .order_by(Correccion.fecha.desc()).first()
        )
        datos["correccion"] = None if correccion is None else {
            "ia_correcta": correccion.ia_correcta,
            "tipo_error": correccion.tipo_error,
            "tipo_error_texto": TIPOS_ERROR.get(correccion.tipo_error),
            "comentario": correccion.comentario,
            "categoria_sugerida": categoria_json(correccion.categoria_sugerida_id),
        }

        validacion = (
            Validacion.query.filter_by(inspeccion_id=inspeccion.id)
            .order_by(Validacion.fecha.desc()).first()
        )
        datos["validacion"] = None if validacion is None else {
            "resultado": validacion.resultado,
            "comentario": validacion.comentario,
            "categoria_final": categoria_json(validacion.categoria_final_id),
        }

    return datos


def distribucion(conteos):
    """conteos: {nivel: cantidad} -> totales y porcentajes por categoría."""
    total = sum(conteos.values())

    def porcentaje(nivel):
        return round(conteos.get(nivel, 0) * 100 / total) if total else 0

    return {
        "total": total,
        "primera": conteos.get(NIVEL_PRIMERA, 0),
        "segunda": conteos.get(NIVEL_SEGUNDA, 0),
        "tercera": conteos.get(NIVEL_TERCERA, 0),
        "primera_porcentaje": porcentaje(NIVEL_PRIMERA),
        "segunda_porcentaje": porcentaje(NIVEL_SEGUNDA),
        "tercera_porcentaje": porcentaje(NIVEL_TERCERA),
    }


def conteo_por_nivel(consulta_inspecciones):
    """Cuenta inspecciones por nivel de calidad a partir de una consulta filtrada de Inspeccion."""
    filas = (
        consulta_inspecciones
        .join(CategoriaCalidad, Inspeccion.categoria_ia_id == CategoriaCalidad.id)
        .with_entities(CategoriaCalidad.nivel, db.func.count(Inspeccion.id))
        .group_by(CategoriaCalidad.nivel)
        .all()
    )
    return {nivel: cantidad for nivel, cantidad in filas}


def notificar(usuarios_ids, tipo, mensaje, inspeccion_id=None):
    for usuario_id in set(usuarios_ids):
        db.session.add(Notificacion(usuario_id=usuario_id, inspeccion_id=inspeccion_id, tipo=tipo, mensaje=mensaje))


def ids_por_rol(nombre_rol):
    return [u.id for u in Usuario.query.join(Rol).filter(Rol.nombre == nombre_rol, Usuario.activo.is_(True)).all()]
