# Veridex en Docker

Levanta la base de datos y el backend con un solo comando, sin instalar Python ni PostgreSQL.

| Servicio | Qué es | Dirección |
|----------|--------|-----------|
| `db` | PostgreSQL 18 | `localhost:5433` (usuario `postgres`, base `veridex`) |
| `backend` | API Flask con Gunicorn | `http://localhost:5000/api` |

La app Flutter **no** va en Docker: se compila e instala en el celular y se conecta a este backend por el puerto 5000.

## Primera vez

1. Instala y abre [Docker Desktop](https://www.docker.com/products/docker-desktop/).
2. Crea tu configuración: copia `.env.ejemplo` como `.env` y cambia la contraseña y la clave.

3. Levanta todo desde la carpeta `docker/`:

   ```bash
   cd docker
   docker compose up -d --build
   ```

4. Comprueba que funciona: `http://localhost:5000/api/auth/login` debe responder (con un error 405 en el navegador, que es normal porque espera un POST).

## Uso diario

```bash
docker compose ps                 # ver estado
docker compose logs -f backend    # ver logs del backend
docker compose stop               # apagar (los datos se conservan)
docker compose start              # volver a encender
docker compose up -d --build      # aplicar cambios del código del backend
```

⚠️ **`docker compose down -v` borra la base de datos del contenedor y las fotos de las inspecciones** (la `-v` elimina los volúmenes `veridex_pgdata` y `veridex_uploads`). Sin `-v` los datos se conservan.

## Datos iniciales

La primera vez que se crea el volumen, PostgreSQL ejecuta los `.sql` de `initdb/`. Si el volumen ya existe, se ignoran.

### Base vacía

La base arranca sin datos: `initdb/01_veridex.sql` crea la estructura y `seed.py` carga roles, categorías, tipos de defecto y un usuario de prueba:

```bash
docker compose exec backend python seed.py
```

### Recargar los datos desde un dump nuevo

```bash
pg_dump -h localhost -U postgres -d veridex -f initdb/01_veridex.sql   # dump de una base PostgreSQL local
docker compose down -v                                                    # ⚠️ borra la base del contenedor
docker compose up -d
```

## Backup de la base del contenedor

```bash
docker compose exec -T db pg_dump -U postgres -d veridex -Fc > veridex_$(date +%Y%m%d_%H%M%S).dump
```

## Archivos

| Archivo | Para qué | ¿En git? |
|---------|----------|----------|
| `docker-compose.yml` | Define los 2 servicios | Sí |
| `backend/Dockerfile` | Imagen del backend (Python 3.14 + Gunicorn) | Sí |
| `.env.ejemplo` | Plantilla de `.env` (por si alguien quiere sus propias claves) | Sí |
| `.env` | Contraseña de la base y clave de los tokens de sesión | **No** (créalo desde `.env.ejemplo`) |
| `initdb/01_veridex.sql` | Estructura de la base (tablas, funciones y triggers), sin datos | Sí |

Las dependencias del backend están en `../backend/requirements.txt`.

## Notas

- **App móvil:** encuentra sola el backend en la red local (prueba el puerto 5000 y confirma con `/api/salud`). No hay que configurar la IP.
- **Puerto 5000:** si tienes el backend corriendo con `python run.py`, apágalo antes de levantar Docker; ambos usan el 5000.
- **Puerto 5433:** el contenedor no choca con un PostgreSQL instalado en el PC (5432). Son bases distintas.
