# backend/app/routes/comun.py
# Rutas que usan todos los roles: notificaciones, imágenes y detalle de inspección.
from flask import Blueprint, current_app, g, jsonify, send_from_directory
from ..models.usuario import db
from ..models.catalogo import CategoriaCalidad
from ..models.inspeccion import Inspeccion
from ..models.soporte import Notificacion
from ..utils.auth import token_requerido
from ..utils.inspecciones import inspeccion_json
from ..utils.tiempo import etiqueta_dia, hora_local

comun_bp = Blueprint('comun', __name__, url_prefix='/api')


@comun_bp.route('/salud', methods=['GET'])
def salud():
    # Sin token: la app la usa para reconocer el servidor de Veridex al buscarlo en la red
    return jsonify({"app": "veridex", "estado": "ok"}), 200


@comun_bp.route('/notificaciones', methods=['GET'])
@token_requerido()
def notificaciones():
    lista = (
        Notificacion.query.filter_by(usuario_id=g.usuario.id)
        .order_by(Notificacion.created_at.desc())
        .limit(50).all()
    )
    return jsonify({
        "no_leidas": sum(1 for n in lista if not n.leida),
        "notificaciones": [{
            "id": n.id,
            "tipo": n.tipo,
            "mensaje": n.mensaje,
            "leida": n.leida,
            "dia": etiqueta_dia(n.created_at),
            "hora": hora_local(n.created_at),
        } for n in lista],
    }), 200


@comun_bp.route('/notificaciones/leidas', methods=['POST'])
@token_requerido()
def marcar_leidas():
    Notificacion.query.filter_by(usuario_id=g.usuario.id, leida=False).update({"leida": True})
    db.session.commit()
    return jsonify({"mensaje": "Notificaciones marcadas como leídas"}), 200


@comun_bp.route('/categorias', methods=['GET'])
@token_requerido()
def categorias():
    lista = CategoriaCalidad.query.order_by(CategoriaCalidad.nivel).all()
    return jsonify({"categorias": [
        {"id": c.id, "nombre": c.nombre, "nivel": c.nivel, "color": c.color} for c in lista
    ]}), 200


@comun_bp.route('/inspecciones/<int:inspeccion_id>', methods=['GET'])
@token_requerido()
def detalle_inspeccion(inspeccion_id):
    inspeccion = db.session.get(Inspeccion, inspeccion_id)
    if inspeccion is None:
        return jsonify({"error": "La inspección no existe"}), 404
    # Un operario solo puede ver sus propias inspecciones
    if g.usuario.rol.nombre == 'Operario' and inspeccion.operario_id != g.usuario.id:
        return jsonify({"error": "No tienes permisos para esta acción"}), 403
    return jsonify({"inspeccion": inspeccion_json(inspeccion, detalle=True)}), 200


@comun_bp.route('/imagenes/<path:archivo>', methods=['GET'])
@token_requerido()
def imagen(archivo):
    # send_from_directory impide salir de la carpeta de imágenes (../)
    return send_from_directory(current_app.config['VERIDEX_UPLOADS'], archivo)
