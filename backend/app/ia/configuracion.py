# app/ia/configuracion.py
# Lee la configuración compartida con el entrenamiento (carpeta ia/config del repo).
# Solo usa la librería estándar para no agregar dependencias al backend.
import json
import os
from functools import lru_cache
from pathlib import Path

# backend/app/ia/configuracion.py -> raíz del repo -> ia/config
_CONFIG_POR_DEFECTO = Path(__file__).resolve().parents[3] / 'ia' / 'config'


def carpeta_config():
    return Path(os.environ.get('VERIDEX_IA_CONFIG', _CONFIG_POR_DEFECTO))


@lru_cache(maxsize=None)
def cargar_clases():
    with open(carpeta_config() / 'clases.json', encoding='utf-8') as f:
        clases = json.load(f)['clases']
    # Validamos que los ids sean 0..n-1 en orden, como exige el formato YOLO
    ids = [c['id'] for c in clases]
    if ids != list(range(len(clases))):
        raise ValueError(f"Los ids de clases.json deben ser 0..{len(clases) - 1} en orden, se encontró {ids}")
    return clases


@lru_cache(maxsize=None)
def cargar_reglas_calidad():
    with open(carpeta_config() / 'calidad.json', encoding='utf-8') as f:
        return json.load(f)


def es_defecto(nombre):
    """La clase 'producto' solo marca dónde está el envase; las demás son defectos."""
    return clase_por_nombre(nombre).get('es_defecto', True)


def clase_por_nombre(nombre):
    for clase in cargar_clases():
        if clase['nombre'] == nombre:
            return clase
    raise KeyError(f"Clase desconocida: {nombre}")
