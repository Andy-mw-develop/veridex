# registrar_entrenamiento.py
# Guarda en PostgreSQL (tablas modelos_ia y entrenamientos) el resultado de ia/scripts/entrenar.py.
# ⚠️ Escribe en la base de datos: haz un backup antes (pg_dump).
#
# Uso:
#   python registrar_entrenamiento.py ../ia/runs/<nombre>/resultado.json [--correo admin@ejemplo.com]
import argparse
import json
import sys
from datetime import datetime

from app import create_app
from app.models.usuario import db, Usuario
from app.models.entrenamiento import ModeloIA, Entrenamiento

parser = argparse.ArgumentParser()
parser.add_argument('resultado', help='ruta a resultado.json')
parser.add_argument('--correo', help='correo del usuario que ejecutó el entrenamiento')
args = parser.parse_args()

with open(args.resultado, encoding='utf-8') as f:
    resultado = json.load(f)

app = create_app()

with app.app_context():
    ejecutado_por = None
    if args.correo:
        usuario = Usuario.query.filter_by(correo=args.correo).first()
        if usuario is None:
            sys.exit(f"No existe el usuario {args.correo}")
        ejecutado_por = usuario.id

    if ModeloIA.query.filter_by(version=resultado['version']).first():
        sys.exit(f"La versión {resultado['version']} ya está registrada")

    fecha_fin = datetime.fromisoformat(resultado['fecha_fin'])

    # Si el modelo se activó, queda como el único activo
    if resultado.get('activado'):
        ModeloIA.query.update({ModeloIA.activo: False})

    modelo = ModeloIA(
        version=resultado['version'],
        precision=resultado['precision'],
        fecha_entrenamiento=fecha_fin.date(),
        activo=bool(resultado.get('activado')),
    )
    db.session.add(modelo)
    db.session.flush()

    db.session.add(Entrenamiento(
        modelo_resultado_id=modelo.id,
        ejecutado_por=ejecutado_por,
        modelo_base=resultado['modelo_base'],
        epocas=resultado['epocas'],
        precision=resultado['precision'],
        recall=resultado['recall'],
        estado='completado',
        fecha_inicio=datetime.fromisoformat(resultado['fecha_inicio']),
        fecha_fin=fecha_fin,
    ))
    db.session.commit()
    print(f"✅ Modelo {modelo.version} registrado (id={modelo.id}, activo={modelo.activo})")
