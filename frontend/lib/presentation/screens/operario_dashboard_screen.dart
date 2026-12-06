import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/routes/app_routes.dart'; // Importamos las rutas
import '../../data/services/api_service.dart';
import '../../data/services/session_service.dart';
import '../widgets/navegacion_rol.dart';
import '../widgets/veridex_ui.dart';

class OperarioDashboardScreen extends StatefulWidget {
  const OperarioDashboardScreen({super.key});

  @override
  State<OperarioDashboardScreen> createState() => _OperarioDashboardScreenState();
}

class _OperarioDashboardScreenState extends State<OperarioDashboardScreen> with RouteAware {
  Map<String, dynamic>? _data;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  // Al volver de un escaneo o del perfil recargamos el resumen
  @override
  void didPopNext() => _cargar();

  Future<void> _cargar() async {
    try {
      final data = await ApiService().getOperarioDashboard();
      if (!mounted) return;
      setState(() {
        _data = data;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      manejarErrorApi(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resumen = _data?['resumen'];
    final recientes = (_data?['recientes'] as List<dynamic>?) ?? [];

    return Scaffold(
      backgroundColor: AppColors.fondoApp,
      body: Column(
        children: [
          // ==========================================
          // ENCABEZADO SUPERIOR
          // ==========================================
          Container(
            padding: const EdgeInsets.only(top: 60, left: 24, right: 24, bottom: 24),
            decoration: const BoxDecoration(color: AppColors.operario),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2), // Corrección a withValues
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Operario',
                        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Panel del Operario',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontFamily: 'Manrope',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('Hola, ${SessionService.nombre}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.notifications_none, color: Colors.white),
                  onPressed: () => mostrarNotificaciones(context, RolApp.operario),
                ),
              ],
            ),
          ),

          // ==========================================
          // CONTENIDO PRINCIPAL
          // ==========================================
          Expanded(
            child: _cargando
                ? cargando(RolApp.operario)
                : RefreshIndicator(
                    color: AppColors.operario,
                    onRefresh: _cargar,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Tarjeta principal de escaneo
                          GestureDetector(
                            onTap: () {
                              // Navegación hacia la cámara
                              Navigator.pushNamed(context, AppRoutes.operarioCaptura);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.operario,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.operario.withValues(alpha: 0.3), // Corrección a withValues
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: const [
                                        Text(
                                          'Nuevo escaneo de calidad',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'Captura el producto y deja que la IA detecte defectos al instante',
                                          style: TextStyle(color: Colors.white70, fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                    child: const Icon(Icons.camera_alt, color: AppColors.operario),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),

                          // 2. Resumen de hoy
                          const Text(
                            'Resumen de hoy',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textoPrincipal,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildSummaryItem('${resumen?['primera'] ?? 0}', 'Primera', AppColors.primeraCalidad),
                              _buildSummaryItem('${resumen?['segunda'] ?? 0}', 'Segunda', AppColors.segundaCalidad),
                              _buildSummaryItem('${resumen?['tercera'] ?? 0}', 'Tercera', AppColors.terceraCalidad),
                            ],
                          ),
                          const SizedBox(height: 32),

                          // 3. Resultados recientes
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Resultados en tiempo real',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textoPrincipal,
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pushNamed(context, AppRoutes.operarioHistorial),
                                child: const Text(
                                  'Ver historial',
                                  style: TextStyle(color: AppColors.operario, fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (recientes.isEmpty)
                            const EstadoVacio(
                              icono: Icons.camera_alt_outlined,
                              mensaje: 'Aún no has escaneado productos',
                            )
                          else
                            ...recientes.map(
                              (inspeccion) => TarjetaInspeccion(
                                inspeccion: inspeccion,
                                subtitulo: haceCuanto(inspeccion['fecha']),
                                onTap: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.operarioResultado,
                                  arguments: {'inspeccion': inspeccion},
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),

      // ==========================================
      // BARRA DE NAVEGACIÓN INFERIOR
      // ==========================================
      bottomNavigationBar: const NavegacionRol(rol: RolApp.operario, actual: 0),
    );
  }

  // Widget auxiliar para los números de resumen
  Widget _buildSummaryItem(String count, String label, Color color) {
    return Column(
      children: [
        Text(
          count,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
      ],
    );
  }
}
