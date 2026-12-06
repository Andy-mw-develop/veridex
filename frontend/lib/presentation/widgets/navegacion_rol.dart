// Barra de navegación inferior de cada rol (guía de estilo, sección 06)
import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_theme.dart';
import 'veridex_ui.dart';

class _Destino {
  final IconData icono;
  final String etiqueta;
  final String ruta;
  const _Destino(this.icono, this.etiqueta, this.ruta);
}

const Map<RolApp, List<_Destino>> _destinos = {
  RolApp.admin: [
    _Destino(Icons.home_outlined, 'Inicio', AppRoutes.adminDashboard),
    _Destino(Icons.description_outlined, 'Reportes', AppRoutes.adminReportes),
    _Destino(Icons.people_outline, 'Usuarios', AppRoutes.adminUsuarios),
    _Destino(Icons.person_outline, 'Perfil', AppRoutes.perfil),
  ],
  RolApp.operario: [
    _Destino(Icons.home_outlined, 'Inicio', AppRoutes.operarioDashboard),
    _Destino(Icons.camera_alt_outlined, 'Escanear', AppRoutes.operarioCaptura),
    _Destino(Icons.person_outline, 'Perfil', AppRoutes.perfil),
  ],
  RolApp.supervisor: [
    _Destino(Icons.home_outlined, 'Inicio', AppRoutes.supervisorDashboard),
    _Destino(Icons.check_circle_outline, 'Validar', AppRoutes.supervisorValidar),
    _Destino(Icons.access_time, 'Historial', AppRoutes.supervisorHistorial),
    _Destino(Icons.person_outline, 'Perfil', AppRoutes.perfil),
  ],
};

class NavegacionRol extends StatelessWidget {
  final RolApp rol;
  final int actual;

  const NavegacionRol({super.key, required this.rol, required this.actual});

  // El panel (Inicio) es siempre la primera pantalla después del login:
  // las demás pestañas se abren encima de él, así la flecha atrás vuelve al panel.
  static void irA(BuildContext context, RolApp rol, int actual, int destino) {
    if (destino == actual) return;
    final navegador = Navigator.of(context);
    final ruta = _destinos[rol]![destino].ruta;

    // La cámara se abre encima de la pantalla actual, igual que la tarjeta de escaneo
    if (ruta == AppRoutes.operarioCaptura) {
      navegador.pushNamed(ruta);
      return;
    }

    navegador.popUntil((route) => route.isFirst);
    if (destino != 0) navegador.pushNamed(ruta);
  }

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: actual,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: rol.color,
      unselectedItemColor: AppColors.textoSecundario,
      backgroundColor: Colors.white,
      onTap: (indice) => irA(context, rol, actual, indice),
      items: [
        for (final destino in _destinos[rol]!)
          BottomNavigationBarItem(icon: Icon(destino.icono), label: destino.etiqueta),
      ],
    );
  }
}
