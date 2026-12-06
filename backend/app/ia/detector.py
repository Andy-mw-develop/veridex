# app/ia/detector.py
# Carga el modelo entrenado y detecta defectos en una imagen.
# Requiere 'ultralytics' instalado en el entorno donde corra (ver ia/requirements.txt).
import json
import os
from pathlib import Path
from .configuracion import cargar_clases

# Pesos que usa el backend por defecto: ia/modelos/actual.pt
_PESOS_POR_DEFECTO = Path(__file__).resolve().parents[3] / 'ia' / 'modelos' / 'actual.pt'


class ModeloNoDisponible(Exception):
    pass


class Detector:
    def __init__(self, ruta_pesos=None):
        self.ruta_pesos = Path(ruta_pesos or os.environ.get('VERIDEX_IA_PESOS', _PESOS_POR_DEFECTO))
        self._modelo = None

    def _cargar(self):
        if self._modelo is not None:
            return self._modelo
        if not self.ruta_pesos.exists():
            raise ModeloNoDisponible(f"No existe el modelo entrenado en {self.ruta_pesos}")
        try:
            from ultralytics import RTDETR, YOLO
        except ImportError as e:
            raise ModeloNoDisponible("Falta instalar 'ultralytics' para usar el modelo") from e

        # actual.json (junto a los pesos) indica si es YOLO o RT-DETR; si no existe, se deduce del nombre
        info = self.info()
        tipo = info.get('tipo') or ('rtdetr' if 'rtdetr' in self.ruta_pesos.name.lower() else 'yolo')
        clase_modelo = RTDETR if tipo == 'rtdetr' else YOLO
        self._modelo = clase_modelo(str(self.ruta_pesos))

        # Las clases del modelo deben coincidir con ia/config/clases.json
        esperadas = [c['nombre'] for c in cargar_clases()]
        del_modelo = [self._modelo.names[i] for i in sorted(self._modelo.names)]
        if del_modelo != esperadas:
            raise ModeloNoDisponible(f"Las clases del modelo {del_modelo} no coinciden con clases.json {esperadas}")
        return self._modelo

    def info(self):
        ruta_info = self.ruta_pesos.with_suffix('.json')
        if ruta_info.exists():
            return json.loads(ruta_info.read_text(encoding='utf-8'))
        return {}

    def detectar(self, imagen, confianza_minima=0.25):
        """imagen: ruta, bytes decodificados (numpy) o PIL. Devuelve lista de detecciones."""
        modelo = self._cargar()
        resultado = modelo.predict(imagen, conf=confianza_minima, verbose=False)[0]

        detecciones = []
        for caja in resultado.boxes:
            clase_id = int(caja.cls.item())
            detecciones.append({
                "clase": modelo.names[clase_id],
                "confianza": round(float(caja.conf.item()), 4),
                "bbox": [round(v, 1) for v in caja.xyxy[0].tolist()],
            })
        return detecciones
