import os
from pathlib import Path
from flask import Flask, jsonify
from flask_socketio import SocketIO
from .models.usuario import db

# Importamos todos los modelos
from .models.usuario import Rol, Usuario
from .models.catalogo import TipoDefecto, LineaProduccion, CategoriaCalidad, Producto
from .models.inspeccion import Inspeccion, InspeccionDefecto
from .models.revision import Correccion, Validacion
from .models.entrenamiento import ModeloIA, ImagenReferencia, AnotacionReferencia, Dataset, DatasetImagen, Entrenamiento
from .models.soporte import Notificacion, Reporte

socketio = SocketIO(cors_allowed_origins="*")

def create_app():
    app = Flask(__name__)

    # En Docker se define DATABASE_URL; sin ella se usa el PostgreSQL local de siempre
    app.config['SQLALCHEMY_DATABASE_URI'] = os.environ.get(
        'DATABASE_URL', 'postgresql://postgres:postgres@localhost:5432/veridex')
    app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False

    # Clave para firmar los tokens de sesión. En producción definir VERIDEX_SECRET_KEY.
    app.config['SECRET_KEY'] = os.environ.get('VERIDEX_SECRET_KEY', 'veridex-clave-solo-desarrollo')

    # Fotos de las inspecciones (en Docker es un volumen para que no se pierdan)
    app.config['VERIDEX_UPLOADS'] = os.environ.get(
        'VERIDEX_UPLOADS', str(Path(__file__).resolve().parents[1] / 'uploads'))
    # Tamaño máximo de la foto que envía la app
    app.config['MAX_CONTENT_LENGTH'] = 15 * 1024 * 1024

    db.init_app(app)
    socketio.init_app(app)

    with app.app_context():
        db.create_all()
        print("✅ ¡Todas las tablas se han creado y sincronizado con PostgreSQL exitosamente!")

    from .routes.auth import auth_bp
    from .routes.admin import admin_bp
    from .routes.operario import operario_bp
    from .routes.supervisor import supervisor_bp
    from .routes.comun import comun_bp
    app.register_blueprint(auth_bp)
    app.register_blueprint(admin_bp)
    app.register_blueprint(operario_bp)
    app.register_blueprint(supervisor_bp)
    app.register_blueprint(comun_bp)

    # La app espera siempre {"error": ...} en JSON
    @app.errorhandler(404)
    def no_encontrado(_):
        return jsonify({"error": "Recurso no encontrado"}), 404

    @app.errorhandler(413)
    def demasiado_grande(_):
        return jsonify({"error": "La imagen es demasiado grande (máximo 15 MB)"}), 413

    @app.errorhandler(500)
    def error_interno(_):
        return jsonify({"error": "Error interno del servidor"}), 500

    return app