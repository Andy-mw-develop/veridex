# seed.py
# Se puede ejecutar varias veces: solo crea lo que todavía no existe.
from app import create_app
from app.models.usuario import db, Rol, Usuario
from app.models.catalogo import CategoriaCalidad, TipoDefecto
from app.ia.configuracion import cargar_clases
from app.utils.auth import fijar_password

app = create_app()

with app.app_context():
    # 1. Crear los roles (los ids los usa el frontend para redirigir)
    for rol_id, nombre in [(1, 'Administrador'), (2, 'Operario'), (3, 'Supervisor')]:
        if db.session.get(Rol, rol_id) is None:
            db.session.add(Rol(id=rol_id, nombre=nombre))

    # 2. Categorías de calidad (el dashboard del admin usa el nivel)
    for cat_id, nombre, color, nivel in [
        (1, 'Primera calidad', '#2E8B57', 1),
        (2, 'Segunda calidad', '#C98A12', 2),
        (3, 'Tercera calidad', '#CD3928', 3),
    ]:
        if db.session.get(CategoriaCalidad, cat_id) is None:
            db.session.add(CategoriaCalidad(id=cat_id, nombre=nombre, color=color, nivel=nivel))

    # 3. Tipos de defecto que detecta la IA (definidos en ia/config/clases.json)
    for clase in cargar_clases():
        if clase.get('es_defecto', True) and db.session.get(TipoDefecto, clase['tipo_defecto_id']) is None:
            db.session.add(TipoDefecto(id=clase['tipo_defecto_id'], nombre=clase['nombre_mostrar'],
                                       descripcion=clase['descripcion']))

    db.session.flush()

    # 4. Crear un usuario de prueba (Operario)
    if Usuario.query.filter_by(correo='operario@ejemplo.com').first() is None:
        operario = Usuario(
            rol_id=2, # Asignamos el rol de Operario
            nombre='Operario de prueba',
            correo='operario@ejemplo.com',
        )
        fijar_password(operario, '123456')  # se guarda solo el hash
        db.session.add(operario)

    # 5. Guardar en la base de datos
    db.session.commit()
    print("✅ Roles, categorías, tipos de defecto y usuario 'operario@ejemplo.com' listos.")
