import 'package:flutter/material.dart';
import '../../presentation/screens/login_screen.dart';
import '../../presentation/screens/operario_dashboard_screen.dart';
import '../../presentation/screens/camera_screen.dart';
import '../../presentation/screens/operario_resultado_screen.dart';
import '../../presentation/screens/operario_correccion_screen.dart';
import '../../presentation/screens/operario_historial_screen.dart';
import '../../presentation/screens/supervisor_dashboard_screen.dart';
import '../../presentation/screens/supervisor_validar_screen.dart';
import '../../presentation/screens/supervisor_historial_screen.dart';
import '../../presentation/screens/admin_dashboard_screen.dart';
import '../../presentation/screens/admin_reportes_screen.dart';
import '../../presentation/screens/admin_usuarios_screen.dart';
import '../../presentation/screens/perfil_screen.dart';

// Avisa a los paneles cuando se vuelve a ellos, para recargar los datos
final RouteObserver<ModalRoute<void>> routeObserver = RouteObserver<ModalRoute<void>>();

class AppRoutes {
  static const String login = '/';

  // Rutas de Operario
  static const String operarioDashboard = '/operario/dashboard';
  static const String operarioCaptura = '/operario/captura';
  static const String operarioResultado = '/operario/resultado';
  static const String operarioCorreccion = '/operario/correccion';
  static const String operarioHistorial = '/operario/historial';

  // Rutas de Supervisor
  static const String supervisorDashboard = '/supervisor/dashboard';
  static const String supervisorValidar = '/supervisor/validar';
  static const String supervisorHistorial = '/supervisor/historial';

  // Rutas de Administrador
  static const String adminDashboard = '/admin/dashboard';
  static const String adminReportes = '/admin/reportes';
  static const String adminUsuarios = '/admin/usuarios';

  // Perfil (el mismo para los tres roles, con el color de cada uno)
  static const String perfil = '/perfil';

  static Map<String, WidgetBuilder> get routes {
    return {
      login: (context) => const LoginScreen(),
      operarioDashboard: (context) => const OperarioDashboardScreen(),
      operarioCaptura: (context) => const CameraScreen(),
      operarioResultado: (context) => const OperarioResultadoScreen(),
      operarioCorreccion: (context) => const OperarioCorreccionScreen(),
      operarioHistorial: (context) => const OperarioHistorialScreen(),
      supervisorDashboard: (context) => const SupervisorDashboardScreen(),
      supervisorValidar: (context) => const SupervisorValidarScreen(),
      supervisorHistorial: (context) => const SupervisorHistorialScreen(),
      adminDashboard: (context) => const AdminDashboardScreen(),
      adminReportes: (context) => const AdminReportesScreen(),
      adminUsuarios: (context) => const AdminUsuariosScreen(),
      perfil: (context) => const PerfilScreen(),
    };
  }
}
