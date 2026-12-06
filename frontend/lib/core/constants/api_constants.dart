class ApiConstants {
  // La app encuentra sola la IP del backend en la red (ver data/services/servidor_service.dart).
  // Ya no hace falta cambiar ninguna IP al cambiar de red.

  // Puerto del backend (docker-compose publica el 5000)
  static const int puerto = 5000;

  // Opcional: dirección fija para cuando el celular y el PC estén en redes distintas
  // (por ejemplo con Tailscale: 'http://100.101.102.103:5000'). Vacío = búsqueda automática.
  static const String servidorFijo = '';
}
