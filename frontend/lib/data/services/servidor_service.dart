// Encuentra el backend de Veridex sin tener que escribir la IP en el código.
//
// Orden de búsqueda:
//   1. El último servidor que funcionó (se guarda en el celular).
//   2. La dirección fija de ApiConstants.servidorFijo, si se configuró (ej. Tailscale).
//   3. Por cable USB con 'adb reverse tcp:5000 tcp:5000' (127.0.0.1) o el emulador (10.0.2.2).
//   4. Las direcciones de la red Wi-Fi / hotspot en la que está el celular: su bloque /24 y,
//      en redes grandes (universidad, empresa), los bloques vecinos.
// Cada candidato se confirma con GET /api/salud, que responde {"app": "veridex"}.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:path_provider/path_provider.dart';
import '../../core/constants/api_constants.dart';

class ServidorService {
  static String? _actual; // ej. 'http://192.168.1.12:5000'
  static Future<String?>? _busquedaEnCurso;

  static const _archivoGuardado = 'servidor_veridex.txt';

  // Interfaces de red local del celular (Wi-Fi, hotspot, cable). Se excluyen los datos móviles.
  static final _interfacesLocales = RegExp(r'^(wlan|swlan|ap|eth|rndis|usb|bt-pan)', caseSensitive: false);

  static const _esperaSalud = Duration(milliseconds: 1500);
  static const _esperaPuerto = Duration(milliseconds: 700);
  static const _conexionesSimultaneas = 256;

  // Servidor en uso (sin '/api'); si aún no se ha encontrado, una dirección que fallará y disparará la búsqueda
  static String get servidor => _actual ?? 'http://127.0.0.1:${ApiConstants.puerto}';

  static bool get conocido => _actual != null;

  // Busca el servidor; si ya hay una búsqueda en curso, espera esa misma
  static Future<String?> buscar() => _busquedaEnCurso ??= _buscar().whenComplete(() => _busquedaEnCurso = null);

  // Devuelve el servidor actual o lo busca si todavía no se conoce
  static Future<String?> asegurar() async => _actual ?? await buscar();

  static Future<String?> _buscar() async {
    final reloj = Stopwatch()..start();
    final guardado = await _leerGuardado();

    // Candidatos rápidos, en orden de preferencia (se prueban todos a la vez)
    final candidatos = <String>{
      ?_actual,
      ?guardado,
      if (ApiConstants.servidorFijo.isNotEmpty) ApiConstants.servidorFijo,
      'http://127.0.0.1:${ApiConstants.puerto}',
      'http://10.0.2.2:${ApiConstants.puerto}',
    }.toList();
    final respuestas = await Future.wait(candidatos.map(esVeridex));
    for (var i = 0; i < candidatos.length; i++) {
      if (respuestas[i]) return _encontrado(candidatos[i], reloj);
    }

    // Recorremos la red local del celular
    final enRed = await _buscarEnRed();
    if (enRed != null) return _encontrado(enRed, reloj);

    debugPrint('Servidor de Veridex no encontrado (${reloj.elapsedMilliseconds} ms)');
    _actual = null;
    return null;
  }

  static String _encontrado(String servidor, Stopwatch reloj) {
    debugPrint('Servidor de Veridex: $servidor (${reloj.elapsedMilliseconds} ms)');
    _actual = servidor;
    _guardar(servidor);
    return servidor;
  }

  // GET /api/salud: confirma que en esa dirección está el backend de Veridex
  static Future<bool> esVeridex(String servidor) async {
    final cliente = HttpClient()..connectionTimeout = _esperaSalud;
    try {
      final peticion = await cliente.getUrl(Uri.parse('$servidor/api/salud')).timeout(_esperaSalud);
      final respuesta = await peticion.close().timeout(_esperaSalud);
      if (respuesta.statusCode != 200) return false;
      final cuerpo = await respuesta.transform(utf8.decoder).join().timeout(_esperaSalud);
      return (jsonDecode(cuerpo) as Map)['app'] == 'veridex';
    } catch (e) {
      debugPrint('$servidor no es Veridex: $e');
      return false;
    } finally {
      cliente.close(force: true);
    }
  }

  // Bloques /24 donde buscar, del más cercano al más lejano. Las redes de casa (192.168.x.x)
  // casi siempre son /24; las de universidades y empresas (10.x, 172.x...) suelen ser más
  // grandes (/16 a /22) y el PC puede quedar en otro bloque, así que ahí se sigue con los vecinos.
  static List<String> _bloques(List<int> ip) {
    final base = '${ip[0]}.${ip[1]}';
    if (ip[0] == 192 && ip[1] == 168) return ['$base.${ip[2]}'];
    return [
      for (var d = 0; d <= 255; d++) ...[
        if (ip[2] - d >= 0) '$base.${ip[2] - d}',
        if (d > 0 && ip[2] + d <= 255) '$base.${ip[2] + d}',
      ],
    ];
  }

  // Prueba el puerto del backend en las direcciones de las redes locales del celular
  static Future<String?> _buscarEnRed() async {
    final List<NetworkInterface> interfaces;
    try {
      interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    } catch (e) {
      debugPrint('No se pudieron leer las interfaces de red: $e');
      return null;
    }
    debugPrint('Interfaces: ${interfaces.map((i) => '${i.name} ${i.addresses.map((a) => a.address).join(',')}').join(' | ')}');

    for (final interfaz in interfaces.where((i) => _interfacesLocales.hasMatch(i.name))) {
      for (final direccion in interfaz.addresses) {
        final partes = direccion.address.split('.').map(int.parse).toList();
        final bloques = _bloques(partes);
        // En el bloque propio, primero las direcciones más comunes para un PC (.2 a .30);
        // en los vecinos, todas (en una red grande .0 y .255 también son equipos)
        final ips = [
          for (var h = 2; h <= 30; h++) '${bloques.first}.$h',
          '${bloques.first}.1',
          for (var h = 31; h <= 254; h++) '${bloques.first}.$h',
          for (final bloque in bloques.skip(1))
            for (var h = 0; h <= 255; h++) '$bloque.$h',
        ]..remove(direccion.address);

        for (var inicio = 0; inicio < ips.length; inicio += _conexionesSimultaneas) {
          final lote = ips.skip(inicio).take(_conexionesSimultaneas);
          final abiertos = (await Future.wait(lote.map(_puertoAbierto))).whereType<String>().toList();
          if (abiertos.isNotEmpty) debugPrint('Puerto ${ApiConstants.puerto} abierto en: $abiertos');
          for (final ip in abiertos) {
            final servidor = 'http://$ip:${ApiConstants.puerto}';
            if (await esVeridex(servidor)) return servidor;
          }
        }
      }
    }
    return null;
  }

  static Future<String?> _puertoAbierto(String ip) async {
    try {
      final socket = await Socket.connect(ip, ApiConstants.puerto, timeout: _esperaPuerto);
      socket.destroy();
      return ip;
    } catch (_) {
      return null;
    }
  }

  static Future<File> _archivo() async => File('${(await getApplicationSupportDirectory()).path}/$_archivoGuardado');

  static Future<String?> _leerGuardado() async {
    try {
      final archivo = await _archivo();
      if (!await archivo.exists()) return null;
      final texto = (await archivo.readAsString()).trim();
      return texto.isEmpty ? null : texto;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _guardar(String servidor) async {
    try {
      await (await _archivo()).writeAsString(servidor);
    } catch (_) {}
  }
}
