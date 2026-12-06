# Backend Flask de Veridex
# Contexto de build: la raíz del repo (necesita backend/ e ia/config/)
# Se construye desde docker/docker-compose.yml
FROM python:3.14-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Dependencias primero para aprovechar la caché de Docker
COPY backend/requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt

# IA: PyTorch solo CPU (la versión con CUDA pesa varios GB) y ultralytics para cargar el modelo.
# OpenCV (dependencia de ultralytics) necesita libGL y glib.
RUN apt-get update \
    && apt-get install -y --no-install-recommends libgl1 libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir torch torchvision --index-url https://download.pytorch.org/whl/cpu \
    && pip install --no-cache-dir "ultralytics>=8.3,<9"

# Código del backend y configuración de la IA (clases y reglas de calidad)
COPY backend/ /app/backend/
COPY ia/config/ /app/ia/config/

WORKDIR /app/backend

# YOLO_CONFIG_DIR: ultralytics guarda ahí sus ajustes (el usuario no tiene permisos en otras rutas)
ENV YOLO_CONFIG_DIR=/tmp/ultralytics

# Usuario sin privilegios
RUN useradd --create-home veridex \
    && mkdir -p /app/backend/uploads \
    && chown veridex:veridex /app/backend/uploads
USER veridex

EXPOSE 5000

# Gunicorn con hilos: compatible con Flask-SocketIO (simple-websocket)
# --access-logfile -: cada petición queda en `docker compose logs backend` para poder rastrear errores
CMD ["gunicorn", "--workers", "1", "--threads", "50", "--bind", "0.0.0.0:5000", "--access-logfile", "-", "run:app"]
