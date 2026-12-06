# IA de Veridex: detección de defectos

El modelo recibe la foto que envía la app y detecta defectos en el empaque. El **backend** convierte esos defectos en una calidad (Primera, Segunda o Tercera). El celular solo toma la foto.

```
App (foto) ──► Backend Flask ──► Detector (modelo) ──► defectos + cajas ──► Calificación ──► Primera / Segunda / Tercera
```

## Defectos que detecta

Definidos en [`config/clases.json`](config/clases.json), la única fuente de las clases (la usan el entrenamiento, el backend y `seed.py`).

| id | Clase | Severidad |
|----|-------|-----------|
| 0 | `etiqueta_rota` | media |
| 1 | `abolladura` | media |
| 2 | `color_incorrecto` | media |
| 3 | `fuga` | alta |

> ⚠️ No cambies el `id` de una clase después de empezar a etiquetar. Para agregar un defecto, añádelo **al final** con el siguiente id.

## Reglas de calidad

Definidas en [`config/calidad.json`](config/calidad.json) y aplicadas en `backend/app/ia/calificacion.py`:

- Ningún defecto (con confianza ≥ 50%) → **Primera calidad**
- Hasta 2 defectos de severidad media → **Segunda calidad**
- Algún defecto de severidad alta (fuga), o más de 2 defectos medios → **Tercera calidad**

Son una propuesta inicial: hay que validarlas con el equipo de calidad de la empresa.

## Modelos propuestos

Todos detectan objetos con su ubicación (cajas) y se entrenan partiendo de un modelo pre-entrenado (*transfer learning*), lo que permite empezar con pocas fotos. Las velocidades son aproximadas para una GPU como la RTX 4070 con imágenes de 640 px.

| Modelo | Velocidad | Precisión | Licencia | Comentario |
|--------|-----------|-----------|----------|------------|
| **YOLO11s** (Ultralytics) | ~3-5 ms/imagen | Buena | AGPL-3.0 | **Recomendado para empezar.** El más fácil de entrenar, buena documentación, corre bien hasta en CPU. Ya está integrado en estos scripts. |
| YOLO26s (Ultralytics) | similar a YOLO11 | Similar o mejor | AGPL-3.0 | Generación más reciente, incluida en la versión instalada. Vale la pena compararlo con YOLO11s: `--modelo yolo26s.pt`. |
| YOLO11n | ~2 ms | Media | AGPL-3.0 | Si el servidor no tiene GPU. |
| YOLO11m | ~6-8 ms | Muy buena | AGPL-3.0 | Si los defectos pequeños (fugas finas, rayas de etiqueta) fallan con la versión s. |
| RT-DETR-l (Ultralytics) | ~10 ms | Muy buena | AGPL-3.0 | Transformer: mejor con defectos pequeños. Ya soportado: `--modelo rtdetr-l.pt`. |
| RF-DETR (Roboflow) | ~5-10 ms | Muy buena con pocos datos | **Apache-2.0** | La mejor alternativa si la licencia importa. Requiere otro script de entrenamiento. |

**Sobre la licencia:** AGPL-3.0 permite uso libre en un proyecto académico, pero si una empresa va a usar el sistema como producto cerrado necesita la licencia comercial de Ultralytics o cambiar a RF-DETR. El dataset sirve igual para ambos (CVAT, Label Studio y Roboflow exportan a los dos formatos).

**Plan sugerido:** empezar con `yolo11s.pt`; si los resultados no alcanzan, probar `yolo11m.pt` o `rtdetr-l.pt` con el mismo dataset (solo cambia `--modelo`) y comparar las métricas.

## Paso a paso

### 1. Instalar el entorno de entrenamiento (una sola vez)

Está separado del backend porque instala PyTorch (ocupa ~6 GB). Probado con ultralytics 8.4.182, torch 2.14.1 + CUDA 13 y la RTX 4070 (un entrenamiento corto de prueba con YOLO11n tomó menos de un minuto).

```bash
python -m venv ia/.venv
ia/.venv/bin/pip install -r ia/requirements.txt
```

### 2. Tomar las fotos

Lee [GUIA_DATOS.md](GUIA_DATOS.md). Resumen: **mínimo 150-300 ejemplos por defecto**, más fotos de productos buenos, con el celular y en la línea real.

### 3. Etiquetar

Dibuja una caja sobre cada defecto con [CVAT](https://www.cvat.ai), [Label Studio](https://labelstud.io) o [Roboflow](https://roboflow.com). Usa exactamente los nombres de clase de la tabla y en ese orden. Exporta en formato **YOLO** y copia las fotos y los `.txt` a `ia/datos/crudos/`.

### 4. Armar el dataset

```bash
ia/.venv/bin/python ia/scripts/preparar_dataset.py
```

Valida las etiquetas y divide las fotos en entrenamiento (70%), validación (20%) y prueba (10%).

### 5. Entrenar

```bash
ia/.venv/bin/python ia/scripts/entrenar.py --modelo yolo11s.pt --activar
```

Usa la GPU y se detiene solo si deja de mejorar. Los resultados y gráficas quedan en `ia/runs/<nombre>/`. Con `--activar`, el mejor modelo se copia a `ia/modelos/actual.pt`, que es el que usa el backend.

**Métricas a mirar** (en el split de prueba): `precision` (de lo que marcó como defecto, cuánto lo era), `recall` (de los defectos reales, cuántos encontró) y `mAP50` (calidad general; > 0.7 es un buen punto de partida). En control de calidad suele importar más el **recall**: es peor dejar pasar una fuga que revisar un falso positivo.

### 6. Probar

```bash
ia/.venv/bin/python ia/scripts/probar.py foto.jpg
```

Muestra los defectos y la calidad asignada, igual que lo hará el backend.

### 7. Registrar en la base de datos

⚠️ Escribe en PostgreSQL: haz un backup antes.

```bash
cd backend && cajita/bin/python registrar_entrenamiento.py ../ia/runs/<nombre>/resultado.json --correo admin@ejemplo.com
```

## Archivos

| Archivo | Para qué |
|---------|----------|
| `config/clases.json` | Clases de defectos (fuente única) |
| `config/calidad.json` | Reglas de defectos → calidad |
| `scripts/preparar_dataset.py` | Valida etiquetas y arma train/val/test |
| `scripts/entrenar.py` | Entrena, evalúa y guarda `resultado.json` |
| `scripts/probar.py` | Prueba el modelo con fotos |
| `../backend/app/ia/detector.py` | Carga el modelo y detecta defectos (lo usa el backend) |
| `../backend/app/ia/calificacion.py` | Aplica las reglas de calidad |
| `../backend/registrar_entrenamiento.py` | Guarda el entrenamiento en `modelos_ia` y `entrenamientos` |

## Pendiente (siguientes pasos)

- Endpoint en el backend que reciba la foto de la app, ejecute el detector y guarde la inspección.
- Conectar la pantalla de resultado de la app con ese endpoint (hoy muestra datos de ejemplo).
- Usar las correcciones de los operarios (`correcciones`) como nuevas fotos para reentrenar.
