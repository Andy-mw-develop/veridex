import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/routes/app_routes.dart';
import '../../data/services/api_service.dart';
import '../widgets/graficos.dart';
import '../widgets/navegacion_rol.dart';
import '../widgets/veridex_ui.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> with RouteAware {
  Map<String, dynamic>? _dashboardData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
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

  // Al volver de otra pantalla (reportes, usuarios...) recargamos los datos
  @override
  void didPopNext() => _fetchDashboardData();

  Future<void> _fetchDashboardData() async {
    try {
      final data = await ApiService().getAdminDashboard();
      if (!mounted) return;
      setState(() {
        _dashboardData = data;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error al cargar el dashboard: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
      manejarErrorApi(context, e);
    }
  }

  void _abrir(int pestana) => NavegacionRol.irA(context, RolApp.admin, 0, pestana);

  @override
  Widget build(BuildContext context) {
    final resumen = _dashboardData?['resumen'];
    final distribucion = _dashboardData?['distribucion'];
    final historial = (_dashboardData?['historial_reciente'] as List<dynamic>?) ?? [];

    return Scaffold(
      backgroundColor: AppColors.fondoApp,
      body: Column(
        children: [
          // ==========================================
          // ENCABEZADO SUPERIOR (AZUL ADMIN)
          // ==========================================
          const EncabezadoPanel(rol: RolApp.admin, titulo: 'Panel de Administrador'),

          // ==========================================
          // CONTENIDO PRINCIPAL
          // ==========================================
          Expanded(
            child: _isLoading
                ? cargando(RolApp.admin)
                : RefreshIndicator(
                    color: AppColors.admin,
                    onRefresh: _fetchDashboardData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Métricas Principales
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TarjetaIndicador(
                                  valor: '${resumen?['inspecciones_hoy'] ?? 0}', etiqueta: 'Inspecciones hoy', color: AppColors.admin),
                              TarjetaIndicador(
                                  valor: '${resumen?['aprobacion_porcentaje'] ?? 0}%',
                                  etiqueta: '% Aprobación',
                                  color: AppColors.primeraCalidad),
                              TarjetaIndicador(
                                  valor: '${resumen?['alertas_activas'] ?? 0}',
                                  etiqueta: 'Alertas activas',
                                  color: AppColors.terceraCalidad),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Distribución de calidad (últimos 7 días)
                          _buildDistribucion(distribucion),
                          const SizedBox(height: 24),

                          // Historial reciente
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              tituloSeccion('Historial reciente'),
                              TextButton(
                                onPressed: () => _abrir(1),
                                child: const Text('Ver todo', style: TextStyle(color: AppColors.admin, fontSize: 12)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (historial.isEmpty)
                            const EstadoVacio(icono: Icons.inventory_2_outlined, mensaje: 'Aún no hay inspecciones registradas')
                          else
                            ...historial.map((inspeccion) => _buildHistorialItem(inspeccion)),
                          const SizedBox(height: 24),

                          // Acciones rápidas
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () => _abrir(1),
                                  child: const Text('Generar reporte',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _abrir(2),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: AppColors.admin, width: 2),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                                    minimumSize: const Size(double.infinity, 50),
                                  ),
                                  child: const Text('Usuarios y roles',
                                      style: TextStyle(color: AppColors.admin, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: Text(
                              _dashboardData?['modelo_activo'] != null
                                  ? 'Modelo de IA en producción: ${_dashboardData!['modelo_activo']}'
                                  : 'Aún no hay un modelo de IA en producción',
                              style: const TextStyle(fontSize: 11, color: AppColors.textoSecundario),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: const NavegacionRol(rol: RolApp.admin, actual: 0),
    );
  }

  Widget _buildDistribucion(Map<String, dynamic>? distribucion) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tituloSeccion('Distribución de calidad'),
          const SizedBox(height: 4),
          const Text('Últimos 7 días', style: TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
          const SizedBox(height: 20),
          Row(
            children: [
              DonaCalidad(
                primera: distribucion?['primera'] ?? 0,
                segunda: distribucion?['segunda'] ?? 0,
                tercera: distribucion?['tercera'] ?? 0,
                textoCentro: '${distribucion?['total'] ?? 0}',
                subtextoCentro: 'inspecciones',
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LeyendaCalidad(
                        etiqueta: 'Primera calidad',
                        porcentaje: distribucion?['primera_porcentaje'] ?? 0,
                        color: AppColors.primeraCalidad),
                    const SizedBox(height: 12),
                    LeyendaCalidad(
                        etiqueta: 'Segunda calidad',
                        porcentaje: distribucion?['segunda_porcentaje'] ?? 0,
                        color: AppColors.segundaCalidad),
                    const SizedBox(height: 12),
                    LeyendaCalidad(
                        etiqueta: 'Tercera calidad',
                        porcentaje: distribucion?['tercera_porcentaje'] ?? 0,
                        color: AppColors.terceraCalidad),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistorialItem(Map<String, dynamic> inspeccion) {
    final operario = inspeccion['operario'] as String? ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borde),
      ),
      child: Row(
        children: [
          AvatarIniciales(iniciales: inicialesDe(operario), color: AppColors.admin, fondo: AppColors.adminFondo),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(operario, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
                Text('${inspeccion['producto']} · ${inspeccion['dia']} ${inspeccion['hora']}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
              ],
            ),
          ),
          EtiquetaEstado.calidad(inspeccion['categoria']),
        ],
      ),
    );
  }
}
