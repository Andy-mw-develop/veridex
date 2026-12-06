from flask import Blueprint, g, request, jsonify
from ..models.usuario import db, Usuario
from ..utils.auth import fijar_password, generar_token, token_requerido, usuario_json, verificar_password

auth_bp = Blueprint('auth', __name__, url_prefix='/api/auth')

LONGITUD_MINIMA_PASSWORD = 6


@auth_bp.route('/login', methods=['POST'])
def login():
    # silent=True evita un error 500 si el cuerpo no es JSON válido
    data = request.get_json(silent=True) or {}
    correo = (data.get('correo') or '').strip()
    password = data.get('password') or ''

    if not correo or not password:
        return jsonify({"error": "Correo y contraseña son obligatorios"}), 400

    # El correo no distingue mayúsculas (el administrador los guarda en minúsculas)
    usuario = Usuario.query.filter(db.func.lower(Usuario.correo) == correo.lower()).first()

    if usuario and verificar_password(usuario, password):
        db.session.commit()  # guarda el hash si la contraseña estaba en texto plano
        if not usuario.activo:
            return jsonify({"error": "El usuario está inactivo"}), 403

        return jsonify({
            "mensaje": "Login exitoso",
            "token": generar_token(usuario),
            "usuario": usuario_json(usuario)
        }), 200
    else:
        return jsonify({"error": "Correo o contraseña incorrectos"}), 401


@auth_bp.route('/me', methods=['GET'])
@token_requerido()
def me():
    # Datos del perfil y validación de que el token guardado sigue vigente
    return jsonify({"usuario": usuario_json(g.usuario)}), 200


@auth_bp.route('/cambiar-password', methods=['POST'])
@token_requerido()
def cambiar_password():
    data = request.get_json(silent=True) or {}
    actual = data.get('actual') or ''
    nueva = data.get('nueva') or ''

    if not verificar_password(g.usuario, actual):
        return jsonify({"error": "La contraseña actual no es correcta"}), 400
    if len(nueva) < LONGITUD_MINIMA_PASSWORD:
        return jsonify({"error": f"La nueva contraseña debe tener al menos {LONGITUD_MINIMA_PASSWORD} caracteres"}), 400

    fijar_password(g.usuario, nueva)
    db.session.commit()
    return jsonify({"mensaje": "Contraseña actualizada"}), 200
