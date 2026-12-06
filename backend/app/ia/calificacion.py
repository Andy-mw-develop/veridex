# app/ia/calificacion.py
# Convierte los defectos detectados por el modelo en una categoría de calidad.
# Las reglas se configuran en ia/config/calidad.json.
from collections import Counter

from .configuracion import cargar_reglas_calidad, clase_por_nombre, es_defecto


def _zonas_separadas(cajas):
    """Cuántos grupos de cajas [x1, y1, x2, y2] quedan al unir las que se tocan."""
    grupo = list(range(len(cajas)))

    def raiz(i):
        while grupo[i] != i:
            i = grupo[i]
        return i

    for i, a in enumerate(cajas):
        for j in range(i + 1, len(cajas)):
            b = cajas[j]
            if a[0] <= b[2] and b[0] <= a[2] and a[1] <= b[3] and b[1] <= a[3]:
                grupo[raiz(i)] = raiz(j)
    return len({raiz(i) for i in range(len(cajas))})


def calificar(detecciones):
    """
    detecciones: lista de dicts {"clase": "fuga", "confianza": 0.91, "bbox": [x1, y1, x2, y2]}
    Devuelve {"nivel": 1|2|3, "categoria": "Primera calidad", "defectos": [...], "confianza": float}
    """
    reglas = cargar_reglas_calidad()
    # La caja del producto no es un defecto: no cuenta para la calificación
    detecciones = [d for d in detecciones if es_defecto(d['clase'])]

    # Ignoramos detecciones con poca confianza; cada clase puede tener su propio mínimo en clases.json
    def confianza_minima(nombre):
        return clase_por_nombre(nombre).get('confianza_minima', reglas['confianza_minima'])

    defectos = [d for d in detecciones if d['confianza'] >= confianza_minima(d['clase'])]

    altas = [d for d in defectos if clase_por_nombre(d['clase'])['severidad'] == 'alta']
    # Contamos tipos de defecto y no cajas: el modelo puede partir un mismo daño en varias cajas
    # pero muchos daños separados de un mismo tipo (p. ej. 3 abolladuras) sí cuentan como daño grave.
    # Las cajas del mismo tipo que se tocan son el mismo daño (el modelo a veces repite cajas encimadas).
    cajas_por_tipo = Counter()
    for clase in {d['clase'] for d in defectos if clase_por_nombre(d['clase'])['severidad'] == 'media'}:
        cajas_por_tipo[clase] = _zonas_separadas([d['bbox'] for d in defectos if d['clase'] == clase])
    muchas_del_mismo_tipo = any(n > reglas['max_defectos_mismo_tipo_para_segunda'] for n in cajas_por_tipo.values())

    if not defectos:
        nivel = 1
    elif altas or muchas_del_mismo_tipo or len(cajas_por_tipo) > reglas['max_defectos_media_para_segunda']:
        nivel = 3
    else:
        nivel = 2

    # Confianza del veredicto: la del defecto más seguro; sin defectos, 1 - la mayor confianza descartada
    if defectos:
        confianza = max(d['confianza'] for d in defectos)
    else:
        confianza = 1 - max((d['confianza'] for d in detecciones), default=0)

    return {
        "nivel": nivel,
        "categoria": reglas['categorias'][str(nivel)],
        "defectos": defectos,
        "confianza": round(confianza, 4),
    }
