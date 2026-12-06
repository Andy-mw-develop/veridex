# backend/app/routes/operario.py
import uuid
from pathlib import Path
from flask import Blueprint, current_app, g, jsonify, request
from ..models.usuario import db
from ..models.catalogo import CategoriaCalidad, LineaProduccion, Producto, TipoDefecto
from ..models.entrenamiento import ModeloIA
from ..models.inspeccion import Inspeccion, InspeccionDefecto
from ..models.revision import Correccion
from ..ia.calificacion import calificar
from ..ia.configuracion import clase_por_nombre
from ..ia.detector import Detector, ModeloNoDisponible
from ..utils.auth import token_requerido
from ..utils.inspecciones import (
    NIVEL_PRIMERA, NIVEL_TERCERA, TIPOS_ERROR, conteo_por_nivel, distribucion, ids_por_rol,
    inspeccion_json, notificar,
)
from ..utils.tiempo import hoy, rango_dias

operario_bp = Blueprint('operario', __name__, url_prefix='/api/operario')

# El modelo se carga una sola vez y se reutiliza en cada análisis
detector = Detector()

# Primeros bytes de los formatos de imagen aceptados
FIRMAS_IMAGEN = {b'\xff\xd8\xff': '.jpg', b'\x89PNG': '.png'}

# Corrección del operario -> categoría que sugiere (los demás tipos no sugieren una)
CATEGORIA_SUGERIDA_POR_ERROR = {'deberia_ser_primera': NIVEL_PRIMERA, 'deberia_ser_tercera': NIVEL_TERCERA}


@operario_bp.route('/dashboard', methods=['GET'])
@token_requerido('Operario')
def dashboard():
    dia = hoy()
    inicio, fin = rango_dias(dia, dia)
    propias_hoy = Inspeccion.query.filter(
        Inspeccion.operario_id == g.usuario.id,
        Inspeccion.fecha_escaneo >= inicio, Inspeccion.fecha_escaneo < fin,
    )
    recientes = (
        Inspeccion.query.filter_by(operario_id=g.usuario.id)
        .order_by(Inspeccion.fecha_escaneo.desc()).limit(5).all()
    )
    return jsonify({
        "resumen": distribucion(conteo_por_nivel(propias_hoy)),
        "recientes": [inspeccion_json(i) for i in recientes],
    }), 200


@operario_bp.route('/historial', methods=['GET'])
@token_requerido('Operario')
def historial():
    inspecciones = (
        Inspeccion.query.filter_by(operario_id=g.usuario.id)
        .order_by(Inspeccion.fecha_escaneo.desc()).limit(100).all()
    )
    return jsonify({"inspecciones": [inspeccion_json(i) for i in inspecciones]}), 200


@operario_bp.route('/productos', methods=['GET'])
@token_requerido('Operario')
def productos():
    """Productos activos, para que el operario elija cuál está inspeccionando."""
    activos = Producto.query.filter(Producto.activo.is_(True)).order_by(Producto.nombre).all()
    return jsonify({"productos": [{"id": p.id, "codigo": p.codigo, "nombre": p.nombre} for p in activos]}), 200


def _resolver(modelo, valor, nombre):
    """
    Producto o línea de la inspección: el enviado por la app o, si no se envía,
    el único registrado. Devuelve (registro, None) o (None, mensaje de error).
    """
    if valor:
        registro = db.session.get(modelo, int(valor)) if str(valor).isdigit() else None
        return (registro, None) if registro else (None, f"El {nombre} indicado no existe")

    consulta = modelo.query
    if modelo is Producto:
        consulta = consulta.filter(Producto.activo.is_(True))
    registros = consulta.limit(2).all()
    if len(registros) == 1:
        return registros[0], None
    if not registros:
        return None, f"No hay ningún {nombre} registrado. Pide al administrador que lo registre"
    return None, f"Hay varios registros de {nombre}: indica cuál se está inspeccionando"


@operario_bp.route('/analizar', methods=['POST'])
@token_requerido('Operario')
def analizar():
    archivo = request.files.get('imagen')
    if archivo is None:
        return jsonify({"error": "No se recibió la imagen"}), 400
    contenido = archivo.read()
    extension = next((ext for firma, ext in FIRMAS_IMAGEN.items() if contenido.startswith(firma)), None)
    if extension is None:
        return jsonify({"error": "La imagen debe ser JPG o PNG"}), 400

    producto, error = _resolver(Producto, request.form.get('producto_id'), 'producto')
    if error:
        return jsonify({"error": error}), 409
    linea, error = _resolver(LineaProduccion, request.form.get('linea_id'), 'línea de producción')
    if error:
        return jsonify({"error": error}), 409

    # Guardamos la foto: queda como evidencia y sirve después para reentrenar el modelo
    carpeta = Path(current_app.config['VERIDEX_UPLOADS']) / 'inspecciones'
    carpeta.mkdir(parents=True, exist_ok=True)
    nombre_archivo = f"{uuid.uuid4().hex}{extension}"
    ruta = carpeta / nombre_archivo
    ruta.write_bytes(contenido)

    try:
        detecciones = detector.detectar(str(ruta))
    except ModeloNoDisponible as e:
        ruta.unlink(missing_ok=True)
        current_app.logger.warning("Modelo de IA no disponible: %s", e)
        return jsonify({"error": "El modelo de IA todavía no está disponible. Aún no se ha entrenado"}), 503
    except Exception:
        ruta.unlink(missing_ok=True)
        current_app.logger.exception("Error al analizar la imagen")
        return jsonify({"error": "No se pudo analizar la imagen"}), 500

    # Si el modelo no ve ningún envase, la foto no es de un producto (un celular, la mesa...)
    minimo = clase_por_nombre('producto')['confianza_minima']
    productos = [d['bbox'] for d in detecciones if d['clase'] == 'producto' and d['confianza'] >= minimo]
    if not productos:
        ruta.unlink(missing_ok=True)
        return jsonify({"error": "No se reconoce ningún producto en la foto. Acércate al envase y tómala de nuevo"}), 422

    # Solo cuentan los defectos que están sobre el envase, no los que el modelo vea en el fondo
    def sobre_un_producto(caja):
        cx, cy = (caja[0] + caja[2]) / 2, (caja[1] + caja[3]) / 2
        return any(p[0] <= cx <= p[2] and p[1] <= cy <= p[3] for p in productos)

    detecciones = [d for d in detecciones if d['clase'] == 'producto' or sobre_un_producto(d['bbox'])]
    resultado = calificar(detecciones)
    categoria = CategoriaCalidad.query.filter_by(nivel=resultado['nivel']).first()

    # Cada clase del modelo apunta a un tipo de defecto de la base (ia/config/clases.json)
    tipos = {}
    for defecto in resultado['defectos']:
        tipo_id = clase_por_nombre(defecto['clase'])['tipo_defecto_id']
        if db.session.get(TipoDefecto, tipo_id) is None:
            ruta.unlink(missing_ok=True)
            return jsonify({"error": "Faltan los tipos de defecto en la base de datos (ejecuta seed.py)"}), 500
        tipos[defecto['clase']] = tipo_id
    if categoria is None:
        ruta.unlink(missing_ok=True)
        return jsonify({"error": "Faltan las categorías de calidad en la base de datos (ejecuta seed.py)"}), 500

    modelo = ModeloIA.query.filter_by(activo=True).order_by(ModeloIA.id.desc()).first()
    inspeccion = Inspeccion(
        operario_id=g.usuario.id,
        producto_id=producto.id,
        linea_id=linea.id,
        modelo_ia_id=modelo.id if modelo else None,
        categoria_ia_id=categoria.id,
        confianza=resultado['confianza'],
        imagen_url=f"/api/imagenes/inspecciones/{nombre_archivo}",
        estado='sin_revisar',
    )
    db.session.add(inspeccion)
    db.session.flush()

    for defecto in resultado['defectos']:
        db.session.add(InspeccionDefecto(
            inspeccion_id=inspeccion.id,
            tipo_defecto_id=tipos[defecto['clase']],
            confianza=defecto['confianza'],
            bounding_box=defecto['bbox'],
        ))

    if resultado['nivel'] == NIVEL_TERCERA:
        notificar(ids_por_rol('Supervisor') + ids_por_rol('Administrador'), 'alerta',
                  f"Tercera calidad: {producto.nombre} en {linea.nombre}", inspeccion.id)

    db.session.commit()
    return jsonify({"inspeccion": inspeccion_json(inspeccion, detalle=True)}), 201


@operario_bp.route('/inspecciones/<int:inspeccion_id>/correccion', methods=['POST'])
@token_requerido('Operario')
def corregir(inspeccion_id):
    inspeccion = db.session.get(Inspeccion, inspeccion_id)
    if inspeccion is None or inspeccion.operario_id != g.usuario.id:
        return jsonify({"error": "La inspección no existe"}), 404
    if Correccion.query.filter_by(inspeccion_id=inspeccion.id).first():
        return jsonify({"error": "Esta inspección ya fue revisada"}), 409

    data = request.get_json(silent=True) or {}
    ia_correcta = data.get('ia_correcta')
    if not isinstance(ia_correcta, bool):
        return jsonify({"error": "Indica si el veredicto de la IA es correcto"}), 400

    tipo_error = None
    categoria_sugerida_id = None
    if not ia_correcta:
        tipo_error = data.get('tipo_error')
        if tipo_error not in TIPOS_ERROR:
            return jsonify({"error": "Selecciona el error del modelo"}), 400
        nivel = CATEGORIA_SUGERIDA_POR_ERROR.get(tipo_error)
        if nivel:
            categoria = CategoriaCalidad.query.filter_by(nivel=nivel).first()
            categoria_sugerida_id = categoria.id if categoria else None

    comentario = (data.get('comentario') or '').strip() or None

    # El trigger trg_correccion_pendiente deja la inspección en estado 'pendiente' para el supervisor
    db.session.add(Correccion(
        inspeccion_id=inspeccion.id,
        operario_id=g.usuario.id,
        categoria_sugerida_id=categoria_sugerida_id,
        ia_correcta=ia_correcta,
        tipo_error=tipo_error,
        comentario=comentario,
    ))
    if not ia_correcta:
        producto = db.session.get(Producto, inspeccion.producto_id)
        notificar(ids_por_rol('Supervisor'), 'validacion',
                  f"{g.usuario.nombre} corrigió el veredicto de {producto.nombre if producto else 'un producto'}",
                  inspeccion.id)
    db.session.commit()

    db.session.refresh(inspeccion)
    return jsonify({"inspeccion": inspeccion_json(inspeccion, detalle=True)}), 201
