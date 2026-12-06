import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show debugPrint;
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'servidor_service.dart';
import 'session_service.dart';

// Se lanza cuando el backend rechaza el token (401): hay que volver a iniciar sesión
class SesionExpiradaException implements Exception {
  final String mensaje;
  SesionExpiradaException(this.mensaje);

  @override
  String toString() => mensaje;
}

// Error con el mensaje que envía el backend en {"error": ...}
class ApiException implements Exception {
  final String mensaje;
  final int? codigo;
  ApiException(this.mensaje, [this.codigo]);

  @override
  String toString() => mensaje;
}

class ApiService {
  // La IP del servidor no se configura: ServidorService la encuentra en la red y
  // la vuelve a buscar si deja de responder (por ejemplo, al cambiar de Wi-Fi).

  // Cliente con tiempo de conexión corto: si el servidor ya no está en esta red se nota rápido
  static final http.Client _cliente = IOClient(HttpClient()..connectionTimeout = const Duration(seconds: 4));

  static const String _sinServidor =
      'No se encontró el servidor de Veridex. Verifica que el celular y el PC estén en la misma red y que el backend esté encendido';

  static const Duration _tiempoMaximo = Duration(seconds: 20);
  // El análisis de la IA puede tardar más que una consulta normal
  static const Duration _tiempoMaximoAnalisis = Duration(seconds: 60);

  // Encabezado con el token para las rutas protegidas (también lo usan las imágenes)
  static Map<String, String> get encabezadosAuth => {'Authorization': 'Bearer ${SessionService.token ?? ''}'};

  // URL completa de una imagen que guarda el backend ('/api/imagenes/...')
  static String urlImagen(String ruta) => '${ServidorService.servidor}$ruta';

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _conectar((api) => _cliente.post(
          Uri.parse('$api/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'correo': email,
            'password': password,
          }),
        ));

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      SessionService.iniciar(data['token'], data['usuario']);
      return data;
    }

    // El error del servidor (ej. credenciales inválidas) se muestra tal cual
    String mensaje = 'Credenciales inválidas';
    try {
      final error = jsonDecode(response.body);
      mensaje = error['error'] ?? mensaje;
    } catch (_) {}
    throw Exception(mensaje);
  }

  // ==========================================
  // PETICIONES GENÉRICAS CON TOKEN
  // ==========================================

  Future<Map<String, dynamic>> _get(String ruta, [Map<String, String>? parametros]) async {
    return _procesar(await _conectar(
        (api) => _cliente.get(Uri.parse('$api$ruta').replace(queryParameters: parametros), headers: encabezadosAuth)));
  }

  Future<Map<String, dynamic>> _post(String ruta, [Map<String, dynamic>? cuerpo]) async {
    return _procesar(await _conectar((api) => _cliente.post(
          Uri.parse('$api$ruta'),
          headers: {...encabezadosAuth, 'Content-Type': 'application/json'},
          body: jsonEncode(cuerpo ?? {}),
        )));
  }

  Future<Map<String, dynamic>> _patch(String ruta, Map<String, dynamic> cuerpo) async {
    return _procesar(await _conectar((api) => _cliente.patch(
          Uri.parse('$api$ruta'),
          headers: {...encabezadosAuth, 'Content-Type': 'application/json'},
          body: jsonEncode(cuerpo),
        )));
  }

  // Hace la petición contra el servidor encontrado. Si no responde (cambio de red),
  // lo busca de nuevo en la red actual y repite la petición una vez.
  Future<http.Response> _conectar(Future<http.Response> Function(String api) peticion,
      {Duration tiempoMaximo = _tiempoMaximo}) async {
    final servidor = await ServidorService.asegurar();
    if (servidor == null) throw ApiException(_sinServidor);
    try {
      return await peticion('$servidor/api').timeout(tiempoMaximo);
    } catch (e) {
      // El detalle queda en el log (flutter logs / logcat) para diagnosticar
      debugPrint('Error de conexión con $servidor: $e');
    }

    // Si el servidor sigue respondiendo, el problema fue esta petición: no la repetimos
    if (await ServidorService.esVeridex(servidor)) {
      throw ApiException('El servidor no respondió a tiempo, intenta de nuevo');
    }
    final nuevo = await ServidorService.buscar();
    if (nuevo == null) throw ApiException(_sinServidor);
    try {
      return await peticion('$nuevo/api').timeout(tiempoMaximo);
    } catch (e) {
      debugPrint('Error de conexión con $nuevo: $e');
      throw ApiException('No se pudo conectar con el servidor');
    }
  }

  Map<String, dynamic> _procesar(http.Response response) {
    if (response.statusCode == 401) {
      SessionService.cerrar();
      throw SesionExpiradaException('Tu sesión expiró, inicia sesión de nuevo');
    }

    Map<String, dynamic>? data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {}

    if (response.statusCode >= 200 && response.statusCode < 300 && data != null) {
      return data;
    }
    throw ApiException(data?['error'] ?? 'Error ${response.statusCode} del servidor', response.statusCode);
  }

  // ==========================================
  // COMÚN (todos los roles)
  // ==========================================

  Future<Map<String, dynamic>> getPerfil() async => (await _get('/auth/me'))['usuario'];

  Future<void> cambiarPassword(String actual, String nueva) => _post('/auth/cambiar-password', {
        'actual': actual,
        'nueva': nueva,
      });

  Future<Map<String, dynamic>> getNotificaciones() => _get('/notificaciones');

  Future<void> marcarNotificacionesLeidas() => _post('/notificaciones/leidas');

  Future<List<dynamic>> getCategorias() async => (await _get('/categorias'))['categorias'];

  Future<Map<String, dynamic>> getInspeccion(int id) async => (await _get('/inspecciones/$id'))['inspeccion'];

  // ==========================================
  // ADMINISTRADOR
  // ==========================================

  Future<Map<String, dynamic>> getAdminDashboard() => _get('/admin/dashboard');

  Future<Map<String, dynamic>> getUsuarios() => _get('/admin/usuarios');

  Future<Map<String, dynamic>> crearUsuario({
    required String nombre,
    required String correo,
    required String password,
    required int rolId,
  }) async =>
      (await _post('/admin/usuarios', {
        'nombre': nombre,
        'correo': correo,
        'password': password,
        'rol_id': rolId,
      }))['usuario'];

  Future<Map<String, dynamic>> cambiarEstadoUsuario(int id, bool activo) async =>
      (await _patch('/admin/usuarios/$id', {'activo': activo}))['usuario'];

  Future<Map<String, dynamic>> getResumenReportes(String periodo, {String? desde, String? hasta}) =>
      _get('/admin/reportes/resumen', {
        'periodo': periodo,
        'desde': ?desde,
        'hasta': ?hasta,
      });

  Future<List<dynamic>> getReportes() async => (await _get('/admin/reportes'))['reportes'];

  Future<Map<String, dynamic>> generarReporte(String periodo, {String? desde, String? hasta}) async =>
      (await _post('/admin/reportes', {
        'periodo': periodo,
        'desde': ?desde,
        'hasta': ?hasta,
      }))['reporte'];

  // Descarga el CSV de un reporte (archivo_url viene del backend)
  Future<Uint8List> descargarReporte(String archivoUrl) async {
    // archivo_url empieza por '/api/...'
    final ruta = archivoUrl.replaceFirst(RegExp(r'^/api'), '');
    final response = await _conectar((api) => _cliente.get(Uri.parse('$api$ruta'), headers: encabezadosAuth));
    if (response.statusCode == 200) return response.bodyBytes;
    _procesar(response);
    throw ApiException('No se pudo descargar el reporte');
  }

  // ==========================================
  // OPERARIO
  // ==========================================

  Future<Map<String, dynamic>> getOperarioDashboard() => _get('/operario/dashboard');

  Future<List<dynamic>> getOperarioHistorial() async => (await _get('/operario/historial'))['inspecciones'];

  // Productos activos, para elegir cuál se está inspeccionando
  Future<List<dynamic>> getProductos() async => (await _get('/operario/productos'))['productos'];

  // Envía la foto al backend: la IA la analiza y se guarda la inspección
  Future<Map<String, dynamic>> analizarImagen(String rutaImagen, {int? productoId}) async {
    // La petición se arma de nuevo en cada intento (un MultipartRequest solo se puede enviar una vez)
    final response = await _conectar((api) async {
      final peticion = http.MultipartRequest('POST', Uri.parse('$api/operario/analizar'))
        ..headers.addAll(encabezadosAuth)
        ..fields.addAll({if (productoId != null) 'producto_id': '$productoId'})
        ..files.add(await http.MultipartFile.fromPath('imagen', rutaImagen));
      return http.Response.fromStream(await _cliente.send(peticion));
    }, tiempoMaximo: _tiempoMaximoAnalisis);
    return _procesar(response)['inspeccion'];
  }

  Future<Map<String, dynamic>> enviarCorreccion(int inspeccionId,
          {required bool iaCorrecta, String? tipoError, String? comentario}) async =>
      (await _post('/operario/inspecciones/$inspeccionId/correccion', {
        'ia_correcta': iaCorrecta,
        'tipo_error': ?tipoError,
        if (comentario != null && comentario.isNotEmpty) 'comentario': comentario,
      }))['inspeccion'];

  // ==========================================
  // SUPERVISOR
  // ==========================================

  Future<Map<String, dynamic>> getSupervisorDashboard() => _get('/supervisor/dashboard');

  Future<List<dynamic>> getPendientes() async => (await _get('/supervisor/pendientes'))['inspecciones'];

  Future<List<dynamic>> getHistorialErrores({int? nivel, String? texto}) async => (await _get('/supervisor/historial', {
        if (nivel != null) 'nivel': '$nivel',
        if (texto != null && texto.isNotEmpty) 'q': texto,
      }))['errores'];

  Future<Map<String, dynamic>> validarInspeccion(int inspeccionId,
          {required String resultado, required int categoriaFinalId, String? comentario}) async =>
      (await _post('/supervisor/inspecciones/$inspeccionId/validacion', {
        'resultado': resultado,
        'categoria_final_id': categoriaFinalId,
        if (comentario != null && comentario.isNotEmpty) 'comentario': comentario,
      }))['inspeccion'];
}
