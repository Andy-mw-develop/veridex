import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:camera/camera.dart'; // <-- 1. Importación de la cámara
import 'core/theme/app_theme.dart';
import 'core/routes/app_routes.dart';
import 'data/services/servidor_service.dart';

// 2. Variable global para guardar las cámaras disponibles del celular
List<CameraDescription> cameras = [];

Future<void> main() async {
  // 3. Obligatorio: asegurar que Flutter esté inicializado antes de buscar hardware
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // 4. Detectar y guardar las cámaras disponibles
    cameras = await availableCameras();
  } catch (e) {
    debugPrint('Error al inicializar la cámara: $e');
  }

  // Empezamos a buscar el backend en la red mientras se muestra el login
  ServidorService.buscar();

  runApp(const VeridexApp());
}

class VeridexApp extends StatelessWidget {
  const VeridexApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Veridex',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: AppRoutes.login,
      routes: AppRoutes.routes,
      navigatorObservers: [routeObserver],
      // Textos del sistema (calendario, botones) en español
      locale: const Locale('es', 'CO'),
      supportedLocales: const [Locale('es', 'CO'), Locale('es'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}