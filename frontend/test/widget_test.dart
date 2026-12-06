import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/main.dart';
import 'package:frontend/core/routes/app_routes.dart';
import 'package:frontend/presentation/screens/operario_correccion_screen.dart';
import 'package:frontend/presentation/screens/operario_resultado_screen.dart';
import 'package:frontend/presentation/widgets/graficos.dart';

void main() {
  testWidgets('La app arranca en la pantalla de login', (WidgetTester tester) async {
    await tester.pumpWidget(const VeridexApp());

    expect(find.text('Iniciar sesión'), findsNWidgets(2)); // título y botón
    expect(find.text('Correo electrónico'), findsOneWidget);
  });

  testWidgets('Login vacío muestra un error', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const VeridexApp());

    await tester.tap(find.widgetWithText(ElevatedButton, 'Iniciar sesión'));
    await tester.pump();

    expect(find.text('Por favor, ingresa tu correo y contraseña'), findsOneWidget);
  });

  // Inspección como la devuelve el backend (con detalle, así la pantalla no llama a la API)
  final inspeccion = {
    'id': 1,
    'producto': 'Bandeja Yogurt 24u',
    'linea': 'Línea 3',
    'operario': 'Daniel Moreno',
    'categoria': {'id': 2, 'nombre': 'Segunda calidad', 'nivel': 2, 'color': '#C98A12'},
    'confianza': 87,
    'estado': 'sin_revisar',
    'hora': '10:42',
    'dia': 'Hoy',
    'imagen_url': null,
    'defectos': [
      {'nombre': 'Etiqueta rota', 'confianza': 81},
    ],
    'correccion': null,
    'validacion': null,
  };

  testWidgets('Resultado -> Corregir veredicto abre la corrección', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      initialRoute: AppRoutes.operarioResultado,
      onGenerateInitialRoutes: (ruta) => [
        MaterialPageRoute(
          settings: RouteSettings(name: ruta, arguments: {'inspeccion': inspeccion}),
          builder: AppRoutes.routes[ruta]!,
        ),
      ],
      routes: AppRoutes.routes,
    ));
    await tester.pumpAndSettle();
    expect(find.byType(OperarioResultadoScreen), findsOneWidget);
    expect(find.text('Bandeja Yogurt 24u'), findsOneWidget);
    expect(find.text('Segunda calidad'), findsOneWidget);
    expect(find.text('Etiqueta rota · 81%'), findsOneWidget);

    await tester.tap(find.text('Corregir veredicto'));
    await tester.pumpAndSettle();

    expect(find.byType(OperarioCorreccionScreen), findsOneWidget);
    expect(find.text('Veredicto de la IA: Segunda calidad - 87% confianza'), findsOneWidget);
  });

  testWidgets('Resultado sin inspección muestra un aviso', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      initialRoute: AppRoutes.operarioResultado,
      routes: AppRoutes.routes,
    ));
    await tester.pumpAndSettle();

    expect(find.text('No hay un análisis para mostrar'), findsOneWidget);
  });

  testWidgets('La dona sin datos muestra cero', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: DonaCalidad(primera: 0, segunda: 0, tercera: 0, textoCentro: '0')),
    ));

    expect(find.text('0'), findsOneWidget);
  });
}
