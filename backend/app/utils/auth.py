# app/utils/auth.py
# Token de sesión firmado con la SECRET_KEY de la app (itsdangerous viene con Flask)
import hmac
from functools import wraps
from flask import current_app, g, jsonify, request
from itsdangerous import BadSignature, SignatureExpired, URLSafeTimedSerializer
from werkzeug.security import check_password_hash, generate_password_hash
from ..models.usuario import db, Usuario
from .tiempo import a_local, fecha_corta

# Duración de la sesión: un turno de 8 horas
DURACION_TOKEN_SEGUNDOS = 8 * 60 * 60


def _serializer():
    return URLSafeTimedSerializer(current_app.config['SECRET_KEY'], salt='veridex-sesion')


def fijar_password(usuario, password):
    """Guarda solo el hash de la contraseña (werkzeug/scrypt), nunca el texto."""
    usuario.password_hash = generate_password_hash(password)


def verificar_password(usuario, password):
    """
    Compara la contraseña con el hash guardado. Las cuentas antiguas tienen la contraseña
    en texto plano: si coincide se acepta y se convierte a hash (hay que hacer commit después).
    """
    guardada = usuario.password_hash or ''
    if guardada.startswith(('scrypt:', 'pbkdf2:')):
        return check_password_hash(guardada, password)
    if hmac.compare_digest(guardada.encode(), password.encode()):
        fijar_password(usuario, password)
        return True
    return False


def generar_token(usuario):
    return _serializer().dumps({"usuario_id": usuario.id, "rol_id": usuario.rol_id})


def token_requerido(*roles):
    """Exige 'Authorization: Bearer <token>'. Si se pasan roles, el usuario debe tener uno de ellos."""
    def decorador(vista):
        @wraps(vista)
        def envoltura(*args, **kwargs):
            encabezado = request.headers.get('Authorization', '')
            if not encabezado.startswith('Bearer '):
                return jsonify({"error": "Falta el token de sesión"}), 401

            try:
                datos = _serializer().loads(encabezado[len('Bearer '):], max_age=DURACION_TOKEN_SEGUNDOS)
            except SignatureExpired:
                return jsonify({"error": "La sesión expiró, inicia sesión de nuevo"}), 401
            except BadSignature:
                return jsonify({"error": "Token de sesión inválido"}), 401

            usuario = db.session.get(Usuario, datos.get("usuario_id"))
            if usuario is None or not usuario.activo:
                return jsonify({"error": "Token de sesión inválido"}), 401

            if roles and usuario.rol.nombre not in roles:
                return jsonify({"error": "No tienes permisos para esta acción"}), 403

            g.usuario = usuario
            return vista(*args, **kwargs)
        return envoltura
    return decorador


def usuario_json(usuario):
    """Datos públicos del usuario (nunca la contraseña)."""
    creado = a_local(usuario.created_at)
    nombres = usuario.nombre.split()
    return {
        "id": usuario.id,
        "nombre": usuario.nombre,
        "correo": usuario.correo,
        "rol_id": usuario.rol_id,
        "rol": usuario.rol.nombre if usuario.rol else None,
        "activo": usuario.activo,
        "codigo": f"EMP-{usuario.id:04d}",
        "iniciales": "".join(n[0] for n in nombres[:2]).upper(),
        "miembro_desde": f"{fecha_corta(creado.date())} {creado.year}" if creado else None,
    }
