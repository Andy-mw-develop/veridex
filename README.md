# Veridex · Gestor de Calidad de Productos

Aplicación móvil que analiza con inteligencia artificial las fotos de los productos en la línea de producción, detecta defectos en los empaques y asigna una categoría de calidad (Primera, Segunda o Tercera).

## Estructura

| Carpeta | Qué contiene |
|---------|--------------|
| `frontend/` | App móvil en Flutter (operario, supervisor y administrador) |
| `backend/` | API en Flask + PostgreSQL (login, tokens de sesión, dashboard) |
| `docker/` | Base de datos y backend listos para levantar con Docker |
| `ia/` | Entrenamiento del modelo que detecta defectos |
| `*.docx`, `*.xlsx` | Documentos del proyecto (acta, EDT, riesgos, RACI, presupuesto) |

## Qué instalar

| Herramienta | Para qué | ¿Quién? |
|-------------|----------|---------|
| [Git](https://git-scm.com) | Descargar el proyecto | Todos |
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) | Base de datos y backend | Todos |
| [Flutter 3.47.7](https://docs.flutter.dev/get-started/install) + Android Studio | Compilar la app en el celular | Quien trabaje en la app |
| Python 3.14 | Entrenar la IA o correr el backend sin Docker | Opcional |

## Puesta en marcha

### 1. Descargar el proyecto

```bash
git clone https://github.com/Andy-mw-develop/veridex.git
cd veridex
```

### 2. Base de datos y backend (Docker)

Copia la plantilla de configuración y pon tus propias claves. Con Docker Desktop abierto:

```bash
cd docker
cp .env.ejemplo .env          # en Windows: copy .env.ejemplo .env  (y edita las claves)
docker compose up -d --build
docker compose exec backend python seed.py    # roles, categorías y usuario de prueba
```

El backend queda en `http://localhost:5000/api`. La estructura de la base (tablas, funciones y triggers) se crea sola la primera vez. Usuario de prueba: `operario@ejemplo.com` / `123456`. Más detalles en [docker/README.md](docker/README.md).

### 3. App móvil (Flutter)

1. **No hay que configurar ninguna IP:** la app busca sola el backend en la red del celular y lo vuelve a buscar si cambias de red. Solo deben estar el celular y el PC en la misma red (Wi-Fi o el hotspot del celular) y el backend encendido. Mantén el celular desbloqueado al abrir la app: con la pantalla bloqueada Android le corta la red.
   - Sin red, por cable USB: ejecuta `adb reverse tcp:5000 tcp:5000` y la app lo encuentra en `127.0.0.1`.
   - El emulador de Android se encuentra solo (`10.0.2.2`).
   - Si el celular y el PC están en redes distintas (por ejemplo, datos móviles), usa una VPN como Tailscale y pon su dirección en `servidorFijo` de `frontend/lib/core/constants/api_constants.dart`.
2. Conecta el celular (o abre un emulador) y ejecuta:

   ```bash
   cd frontend
   flutter pub get
   flutter run
   ```

### 4. Inteligencia artificial (opcional)

Para entrenar el modelo de detección de defectos, sigue [ia/README.md](ia/README.md). Cómo tomar y etiquetar las fotos: [ia/GUIA_DATOS.md](ia/GUIA_DATOS.md).

## Backend sin Docker (opcional)

Si prefieres usar un PostgreSQL instalado en tu PC (`localhost:5432`, base `veridex`):

```bash
cd backend
python -m venv .venv
.venv/bin/pip install -r requirements.txt     # en Windows: .venv\Scripts\pip
.venv/bin/python seed.py                       # roles, categorías y usuario de prueba
.venv/bin/python run.py
```

Para usar otra base, define la variable `DATABASE_URL` (por ejemplo `postgresql://usuario:clave@host:5432/veridex`).

## Seguridad

- `docker/.env` (contraseñas) no se sube a Git: cada uno crea el suyo desde `docker/.env.ejemplo`.
- Las contraseñas de los usuarios se guardan con hash (werkzeug/scrypt).

## Equipo

Proyecto universitario hecho en equipo por:

- Andrés Andrade
- Roy Rojas
- Carlos Andrés Montoya Quintero
- Daniel Moreno
- Luis Forero
- Sara Vargas

Repositorio original del equipo: privado. Esta es una versión pública sin datos de la empresa ni de los usuarios.
