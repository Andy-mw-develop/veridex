// Guarda en memoria el token y el usuario de la sesión actual.
// Se pierde al cerrar la app, por lo que hay que volver a iniciar sesión.
class SessionService {
  static String? token;
  static Map<String, dynamic>? usuario;

  static bool get haySesion => token != null;

  static String get nombre => usuario?['nombre'] ?? '';
  static int? get rolId => usuario?['rol_id'];

  static void iniciar(String nuevoToken, Map<String, dynamic> datosUsuario) {
    token = nuevoToken;
    usuario = datosUsuario;
  }

  static void cerrar() {
    token = null;
    usuario = null;
  }
}
