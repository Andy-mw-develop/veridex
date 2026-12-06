"""
Prueba el modelo con una o varias fotos y muestra los defectos y la calidad asignada,
exactamente como lo hará el backend.

Uso:
    python ia/scripts/probar.py foto.jpg
    python ia/scripts/probar.py carpeta_con_fotos/ --pesos ia/runs/<nombre>/weights/best.pt
"""
import argparse
from pathlib import Path

from _rutas import MODELOS
from ia.calificacion import calificar
from ia.detector import Detector, ModeloNoDisponible

EXTENSIONES = {'.jpg', '.jpeg', '.png', '.bmp', '.webp'}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('entrada', type=Path, help='foto o carpeta de fotos')
    parser.add_argument('--pesos', type=Path, default=MODELOS / 'actual.pt')
    args = parser.parse_args()

    fotos = [args.entrada] if args.entrada.is_file() else sorted(
        p for p in args.entrada.rglob('*') if p.suffix.lower() in EXTENSIONES)

    detector = Detector(args.pesos)
    try:
        for foto in fotos:
            resultado = calificar(detector.detectar(str(foto)))
            defectos = ", ".join(f"{d['clase']} ({d['confianza']:.0%})" for d in resultado['defectos']) or "ninguno"
            print(f"{foto.name}: {resultado['categoria']} | defectos: {defectos}")
    except ModeloNoDisponible as e:
        raise SystemExit(f"❌ {e}")


if __name__ == '__main__':
    main()
