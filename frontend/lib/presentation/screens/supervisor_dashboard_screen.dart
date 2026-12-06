import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/routes/app_routes.dart';
import '../../data/services/api_service.dart';
import '../widgets/graficos.dart';
import '../widgets/navegacion_rol.dart';
import '../widgets/veridex_ui.dart';

class SupervisorDashboardScreen extends StatefulWidget {
  const SupervisorDashboardScreen({super.key});

  @override
  State<SupervisorDashboardScreen> createState() => _SupervisorDashboardScreenState();
}

class _SupervisorDashboardScreenState extends State<SupervisorDashboardScreen> with RouteAware {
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

  // Al volver de validar una prueba recargamos los contadores
  @override
  void didPopNext() => _cargar();

  Future<void> _cargar() async {
    try {
      final data = await ApiService().getSupervisorDashboard();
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

  void _revisar(Map<String, dynamic> inspeccion) =>
      Navigator.pushNamed(context, AppRoutes.supervisorValidar, arguments: inspeccion['id']);

  @override
  Widget build(BuildContext context) {
    final resumen = _data?['resumen'];
    final distribucion = _data?['distribucion'];
    final pendientes = (_data?['pendientes'] as List<dynamic>?) ?? [];

    return Scaffold(
      backgroundColor: AppColors.fondoApp,
      body: Column(
        children: [
          // ==========================================
          // ENCABEZADO SUPERIOR (MORADO)
          // ==========================================
          const EncabezadoPanel(rol: RolApp.supervisor, titulo: 'Panel del Supervisor'),

          // ==========================================
          // CONTENIDO PRINCIPAL
          // ==========================================
          Expanded(
            child: _cargando
                ? cargando(RolApp.supervisor)
                : RefreshIndicator(
                    color: AppColors.supervisor,
                    onRefresh: _cargar,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Tarjetas de Resumen Numérico
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TarjetaIndicador(
                                  valor: '${resumen?['por_validar'] ?? 0}', etiqueta: 'Por validar', color: AppColors.supervisor),
                              TarjetaIndicador(
                                  valor: '${resumen?['validadas_hoy'] ?? 0}',
                                  etiqueta: 'Validadas hoy',
                                  color: AppColors.primeraCalidad),
                              TarjetaIndicador(
                                  valor: '${resumen?['rechazadas_hoy'] ?? 0}',
                                  etiqueta: 'Rechazadas',
                                  color: AppColors.terceraCalidad),
                            ],
                          ),
                          const SizedBox(height: 32),

                          // 2. Gráfico de Distribución General
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.borde),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                tituloSeccion('Distribución general'),
                                const SizedBox(height: 4),
                                const Text('Planta completa - hoy',
                                    style: TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    DonaCalidad(
                                      primera: distribucion?['primera'] ?? 0,
                                      segunda: distribucion?['segunda'] ?? 0,
                                      tercera: distribucion?['tercera'] ?? 0,
                                      textoCentro: '${distribucion?['primera_porcentaje'] ?? 0}%',
                                      subtextoCentro: 'primera',
                                      tamano: 100,
                                    ),
                                    const SizedBox(width: 24),
                                    // Leyenda del gráfico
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
                          ),
                          const SizedBox(height: 32),

                          // 3. Lista de Pruebas por validar
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              tituloSeccion('Pruebas por validar'),
                              TextButton(
                                onPressed: _verTodas,
                                child: const Text('Ver todas', style: TextStyle(color: AppColors.supervisor, fontSize: 12)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (pendientes.isEmpty)
                            const EstadoVacio(icono: Icons.check_circle_outline, mensaje: 'No hay pruebas por validar')
                          else
                            for (var i = 0; i < pendientes.length; i++)
                              _buildValidationItem(
                                pendientes[i],
                                isHighlighted: i == 0, // Mockup muestra la primera tarjeta con borde de color
                              ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),

      // ==========================================
      // BARRA DE NAVEGACIÓN INFERIOR (4 ítems para Supervisor)
      // ==========================================
      bottomNavigationBar: const NavegacionRol(rol: RolApp.supervisor, actual: 0),
    );
  }

  // Todas las pruebas pendientes en una hoja inferior
  Future<void> _verTodas() async {
    final List<dynamic> todas;
    try {
      todas = await ApiService().getPendientes();
    } catch (e) {
      if (mounted) manejarErrorApi(context, e);
      return;
    }
    if (!mounted) return;
    final seleccionada = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.fondoApp,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (contextoHoja) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        builder: (_, controlador) => ListView(
          controller: controlador,
          padding: const EdgeInsets.all(24),
          children: [
            tituloSeccion('Pruebas por validar (${todas.length})'),
            const SizedBox(height: 16),
            if (todas.isEmpty)
              const EstadoVacio(icono: Icons.check_circle_outline, mensaje: 'No hay pruebas por validar')
            else
              for (final inspeccion in todas)
                _buildValidationItem(inspeccion, onRevisar: () => Navigator.pop(contextoHoja, inspeccion)),
          ],
        ),
      ),
    );
    if (seleccionada != null) _revisar(seleccionada);
  }

  // Widget para las tarjetas de validación pendientes
  Widget _buildValidationItem(Map<String, dynamic> inspeccion, {bool isHighlighted = false, VoidCallback? onRevisar}) {
    final statusColor = colorCalidad(inspeccion['categoria']?['nivel'] as int?);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isHighlighted ? statusColor : AppColors.borde,
          width: isHighlighted ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(inspeccion['producto'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
                const SizedBox(height: 4),
                Text('${inspeccion['operario']} - ${inspeccion['linea']}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
                const SizedBox(height: 8),
                Text(nombreCortoCalidad(inspeccion['categoria']),
                    style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: onRevisar ?? () => _revisar(inspeccion),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.supervisor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              minimumSize: Size.zero, // Quita el tamaño mínimo global
            ),
            child: const Text('Revisar', style: TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
