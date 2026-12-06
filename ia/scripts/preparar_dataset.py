"""
Valida las fotos etiquetadas y arma el dataset en formato YOLO (train/val/test).

Entrada (ia/datos/crudos/ por defecto), tal como lo exportan CVAT, Label Studio o Roboflow en "YOLO":
    foto_001.jpg   foto_001.txt
    foto_002.jpg   foto_002.txt     <- un .txt vacío = producto sin defectos
Cada línea del .txt:  <clase_id> <x_centro> <y_centro> <ancho> <alto>   (valores entre 0 y 1)

Salida (ia/datos/dataset/):
    images/{train,val,test}/  labels/{train,val,test}/  data.yaml

Uso:
    python ia/scripts/preparar_dataset.py
    python ia/scripts/preparar_dataset.py --entrada otra/carpeta --val 0.2 --test 0.1
"""
import argparse
import random
import shutil
import sys
from collections import Counter, defaultdict
from pathlib import Path

from _rutas import DATASET, DATOS_CRUDOS
from ia.configuracion import cargar_clases

EXTENSIONES = {'.jpg', '.jpeg', '.png', '.bmp', '.webp'}


def validar_etiqueta(ruta_txt, num_clases):
    """Devuelve (clases_presentes, errores)."""
    clases, errores = [], []
    for n, linea in enumerate(ruta_txt.read_text().splitlines(), start=1):
        if not linea.strip():
            continue
        partes = linea.split()
        if len(partes) != 5:
            errores.append(f"{ruta_txt.name}:{n} debe tener 5 valores, tiene {len(partes)}")
            continue
        try:
            clase = int(partes[0])
            coords = [float(v) for v in partes[1:]]
        except ValueError:
            errores.append(f"{ruta_txt.name}:{n} contiene valores no numéricos")
            continue
        if not 0 <= clase < num_clases:
            errores.append(f"{ruta_txt.name}:{n} clase {clase} fuera de rango (0..{num_clases - 1})")
        if not all(0 <= v <= 1 for v in coords) or coords[2] == 0 or coords[3] == 0:
            errores.append(f"{ruta_txt.name}:{n} coordenadas deben estar entre 0 y 1 y la caja no puede medir 0")
        clases.append(clase)
    return clases, errores


def dividir(items, val, test, semilla):
    """Divide manteniendo la proporción de cada combinación de defectos en los 3 grupos."""
    grupos = defaultdict(list)
    for item in items:
        grupos[tuple(sorted(set(item['clases'])))].append(item)

    rng = random.Random(semilla)
    division = {'train': [], 'val': [], 'test': []}
    for grupo in grupos.values():
        rng.shuffle(grupo)
        n_test = round(len(grupo) * test)
        n_val = round(len(grupo) * val)
        division['test'] += grupo[:n_test]
        division['val'] += grupo[n_test:n_test + n_val]
        division['train'] += grupo[n_test + n_val:]
    return division


def escribir_data_yaml(destino, clases):
    # YAML escrito a mano para no depender de pyyaml
    lineas = [
        "# Generado por ia/scripts/preparar_dataset.py - no editar a mano",
        f"path: {destino.resolve()}",
        "train: images/train",
        "val: images/val",
        "test: images/test",
        "names:",
    ] + [f"  {c['id']}: {c['nombre']}" for c in clases]
    (destino / 'data.yaml').write_text("\n".join(lineas) + "\n", encoding='utf-8')


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--entrada', type=Path, default=DATOS_CRUDOS)
    parser.add_argument('--salida', type=Path, default=DATASET)
    parser.add_argument('--val', type=float, default=0.2, help='proporción para validación (0.2 = 20%%)')
    parser.add_argument('--test', type=float, default=0.1, help='proporción para prueba final')
    parser.add_argument('--semilla', type=int, default=42)
    args = parser.parse_args()

    clases = cargar_clases()
    imagenes = sorted(p for p in args.entrada.rglob('*') if p.suffix.lower() in EXTENSIONES)
    if not imagenes:
        sys.exit(f"No hay imágenes en {args.entrada}")

    items, errores, sin_etiqueta = [], [], []
    for imagen in imagenes:
        txt = imagen.with_suffix('.txt')
        if not txt.exists():
            sin_etiqueta.append(imagen.name)
            continue
        clases_img, errores_img = validar_etiqueta(txt, len(clases))
        errores += errores_img
        items.append({'imagen': imagen, 'etiqueta': txt, 'clases': clases_img})

    if sin_etiqueta:
        errores.append(f"{len(sin_etiqueta)} imágenes sin .txt (si no tienen defectos, crea un .txt vacío): "
                       + ", ".join(sin_etiqueta[:10]) + (" ..." if len(sin_etiqueta) > 10 else ""))
    if errores:
        print("❌ Corrige estos problemas antes de entrenar:")
        for e in errores:
            print("   -", e)
        sys.exit(1)

    division = dividir(items, args.val, args.test, args.semilla)

    # Reconstruimos la carpeta de salida desde cero
    if args.salida.exists():
        shutil.rmtree(args.salida)
    for parte, lista in division.items():
        (args.salida / 'images' / parte).mkdir(parents=True)
        (args.salida / 'labels' / parte).mkdir(parents=True)
        for item in lista:
            shutil.copy2(item['imagen'], args.salida / 'images' / parte / item['imagen'].name)
            shutil.copy2(item['etiqueta'], args.salida / 'labels' / parte / item['etiqueta'].name)
    escribir_data_yaml(args.salida, clases)

    # Resumen
    print(f"✅ Dataset listo en {args.salida}")
    for parte, lista in division.items():
        conteo = Counter(c for item in lista for c in item['clases'])
        sin_defecto = sum(1 for item in lista if not item['clases'])
        detalle = ", ".join(f"{clases[i]['nombre']}={conteo.get(i, 0)}" for i in range(len(clases)))
        print(f"   {parte:5}: {len(lista):4} imágenes | sin defecto={sin_defecto} | {detalle}")

    total = Counter(c for item in items for c in item['clases'])
    pocas = [clases[i]['nombre'] for i in range(len(clases)) if total.get(i, 0) < 100]
    if pocas:
        print(f"⚠️  Menos de 100 ejemplos de: {', '.join(pocas)}. El modelo aprenderá mal esas clases.")


if __name__ == '__main__':
    main()
