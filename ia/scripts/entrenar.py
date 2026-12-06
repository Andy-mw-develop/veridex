"""
Entrena el detector de defectos con Ultralytics y guarda las métricas.

Modelos soportados (se descargan solos la primera vez):
    yolo11n.pt   más rápido, menos preciso
    yolo11s.pt   equilibrio velocidad/precisión (por defecto)
    yolo11m.pt   más preciso, más lento
    rtdetr-l.pt  transformer, más preciso con objetos pequeños, más lento

Uso:
    python ia/scripts/entrenar.py
    python ia/scripts/entrenar.py --modelo yolo11m.pt --epocas 150 --nombre prueba_m
    python ia/scripts/entrenar.py --activar      # copia el mejor modelo a ia/modelos/actual.pt

Al terminar deja ia/runs/<nombre>/resultado.json, que se registra en la base de datos con:
    python backend/registrar_entrenamiento.py ia/runs/<nombre>/resultado.json
"""
import argparse
import json
import shutil
import sys
from datetime import datetime
from pathlib import Path

from _rutas import DATASET, MODELOS, RUNS


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--modelo', default='yolo11s.pt', help='pesos base pre-entrenados')
    parser.add_argument('--epocas', type=int, default=100)
    parser.add_argument('--imgsz', type=int, default=640, help='tamaño de imagen para entrenar')
    parser.add_argument('--batch', type=int, default=-1, help='-1 = automático según la memoria de la GPU')
    parser.add_argument('--paciencia', type=int, default=20, help='detiene si no mejora en N épocas')
    parser.add_argument('--dispositivo', default='0', help="'0' = primera GPU, 'cpu' = sin GPU")
    parser.add_argument('--nombre', default=None, help='nombre de la corrida (por defecto, fecha y modelo)')
    parser.add_argument('--activar', action='store_true', help='usar este modelo en el backend')
    parser.add_argument('--data', type=Path, default=DATASET / 'data.yaml', help='data.yaml del dataset')
    parser.add_argument('--salida', type=Path, default=RUNS, help='carpeta donde guardar las corridas')
    args = parser.parse_args()

    data_yaml = args.data
    if not data_yaml.exists():
        sys.exit(f"No existe {data_yaml}. Corre primero: python ia/scripts/preparar_dataset.py")

    try:
        from ultralytics import RTDETR, YOLO
    except ImportError:
        sys.exit("Falta ultralytics. Instala el entorno: python -m venv ia/.venv && ia/.venv/bin/pip install -r ia/requirements.txt")

    nombre = args.nombre or f"{datetime.now():%Y%m%d_%H%M}_{Path(args.modelo).stem}"
    clase_modelo = RTDETR if 'rtdetr' in args.modelo.lower() else YOLO

    inicio = datetime.now()
    modelo = clase_modelo(args.modelo)
    modelo.train(
        data=str(data_yaml),
        epochs=args.epocas,
        imgsz=args.imgsz,
        batch=args.batch,
        patience=args.paciencia,
        device=args.dispositivo,
        project=str(args.salida),
        name=nombre,
        exist_ok=False,
        # Aumentos de datos: sin cambios de tono porque "color_incorrecto" es una clase
        hsv_h=0.0,
        hsv_s=0.2,
        fliplr=0.5,
    )
    fin = datetime.now()

    # Ultralytics puede cambiar el nombre de la carpeta si ya existe
    carpeta = Path(modelo.trainer.save_dir)
    mejor = carpeta / 'weights' / 'best.pt'

    # Evaluación final con el split de prueba (imágenes que el modelo nunca vio)
    metricas = clase_modelo(str(mejor)).val(data=str(data_yaml), split='test', device=args.dispositivo,
                                            project=str(args.salida), name=f"{carpeta.name}_test")
    resultado = {
        "version": carpeta.name,
        "modelo_base": args.modelo,
        "epocas": args.epocas,
        "precision": round(float(metricas.box.mp), 4),
        "recall": round(float(metricas.box.mr), 4),
        "map50": round(float(metricas.box.map50), 4),
        "map50_95": round(float(metricas.box.map), 4),
        "pesos": str(mejor),
        "fecha_inicio": inicio.isoformat(timespec='seconds'),
        "fecha_fin": fin.isoformat(timespec='seconds'),
        "activado": args.activar,
    }
    (carpeta / 'resultado.json').write_text(json.dumps(resultado, indent=2, ensure_ascii=False), encoding='utf-8')

    if args.activar:
        # El backend carga ia/modelos/actual.pt; actual.json le dice qué tipo de modelo es
        shutil.copy2(mejor, MODELOS / 'actual.pt')
        info = {"version": carpeta.name, "tipo": "rtdetr" if clase_modelo is RTDETR else "yolo"}
        (MODELOS / 'actual.json').write_text(json.dumps(info, indent=2), encoding='utf-8')
        print(f"✅ Modelo activado en {MODELOS / 'actual.pt'}")

    print(f"✅ Entrenamiento terminado: precision={resultado['precision']} recall={resultado['recall']} "
          f"mAP50={resultado['map50']}")
    print(f"   Registra en la base de datos con: python backend/registrar_entrenamiento.py {carpeta / 'resultado.json'}")


if __name__ == '__main__':
    main()
