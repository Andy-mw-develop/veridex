import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/api_service.dart';
import '../widgets/graficos.dart';
import '../widgets/navegacion_rol.dart';
import '../widgets/veridex_ui.dart';

class AdminReportesScreen extends StatefulWidget {
  const AdminReportesScreen({super.key});

  @override
  State<AdminReportesScreen> createState() => _AdminReportesScreenState();
}

class _AdminReportesScreenState extends State<AdminReportesScreen> {
  final _api = ApiService();

  // Periodos que entiende el backend
  static const _periodos = {'hoy': 'Hoy', 'semana': 'Semana', 'mes': 'Mes', 'personalizado': 'Personalizado'};

  String _periodo = 'semana';
  DateTimeRange? _rangoPersonalizado;
  Map<String, dynamic>? _resumen;
  List<dynamic> _reportes = [];
  bool _cargando = true;
  bool _generando = false;
  int? _descargando;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  String _fechaIso(DateTime fecha) =>
      '${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';

  String? get _desde => _periodo == 'personalizado' ? _fechaIso(_rangoPersonalizado!.start) : null;
  String? get _hasta => _periodo == 'personalizado' ? _fechaIso(_rangoPersonalizado!.end) : null;

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    try {
      final resultados = await Future.wait([
        _api.getResumenReportes(_periodo, desde: _desde, hasta: _hasta),
        _api.getReportes(),
      ]);
      if (!mounted) return;
      setState(() {
        _resumen = resultados[0] as Map<String, dynamic>;
        _reportes = resultados[1] as List<dynamic>;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      manejarErrorApi(context, e);
    }
  }

  Future<void> _seleccionarPeriodo(String periodo) async {
    if (periodo == 'personalizado') {
      final hoy = DateTime.now();
      final rango = await showDateRangePicker(
        context: context,
        firstDate: DateTime(hoy.year - 2),
        lastDate: hoy,
        initialDateRange: _rangoPersonalizado ?? DateTimeRange(start: hoy.subtract(const Duration(days: 6)), end: hoy),
        builder: (context, child) => Theme(
          data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: AppColors.admin)),
          child: child!,
        ),
      );
      if (rango == null) return;
      _rangoPersonalizado = rango;
    }
    setState(() => _periodo = periodo);
    _cargar();
  }

  Future<void> _generarReporte() async {
    setState(() => _generando = true);
    try {
      final reporte = await _api.generarReporte(_periodo, desde: _desde, hasta: _hasta);
      if (!mounted) return;
      setState(() => _reportes.insert(0, reporte));
      mostrarMensaje(context, '${reporte['tipo']} generado', error: false);
    } catch (e) {
      if (mounted) manejarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _generando = false);
    }
  }

  // Descarga el CSV y abre el menú del sistema para guardarlo o compartirlo
  Future<void> _descargar(Map<String, dynamic> reporte) async {
    setState(() => _descargando = reporte['id']);
    try {
      final bytes = await _api.descargarReporte(reporte['archivo_url']);
      final nombre = 'veridex_reporte_${reporte['desde']}_${reporte['hasta']}.csv';
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'text/csv', name: nombre)],
        fileNameOverrides: [nombre],
        subject: reporte['tipo'],
      ));
    } catch (e) {
      if (mounted) manejarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _descargando = null);
    }
  }

  String get _subtituloTendencia {
    if (_resumen == null) return '';
    final porHora = _resumen!['desde'] == _resumen!['hasta'];
    final texto = switch (_periodo) {
      'hoy' => 'Hoy',
      'semana' => 'Últimos 7 días',
      'mes' => 'Últimos 30 días',
      _ => '${_resumen!['desde']} a ${_resumen!['hasta']}',
    };
    return '$texto · % primera calidad${porHora ? ' por hora' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoApp,
      appBar: const VeridexAppBar(titulo: 'Reportes', rol: RolApp.admin),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              color: AppColors.admin,
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  // Selector de periodo
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final periodo in _periodos.entries)
                          ChipFiltro(
                            texto: periodo.value,
                            seleccionado: _periodo == periodo.key,
                            color: AppColors.admin,
                            onTap: () => _seleccionarPeriodo(periodo.key),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_cargando)
                    const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: CircularProgressIndicator(color: AppColors.admin)))
                  else ...[
                    _buildTendencia(),
                    const SizedBox(height: 24),
                    tituloSeccion('Resumen del periodo'),
                    const SizedBox(height: 12),
                    _buildResumen(),
                    const SizedBox(height: 24),
                    tituloSeccion('Reportes generados'),
                    const SizedBox(height: 12),
                    if (_reportes.isEmpty)
                      const EstadoVacio(icono: Icons.description_outlined, mensaje: 'Aún no se ha generado ningún reporte')
                    else
                      ..._reportes.map((reporte) => _buildReporte(reporte)),
                  ],
                ],
              ),
            ),
          ),
          // Botón fijo abajo
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: ElevatedButton(
              onPressed: _cargando || _generando ? null : _generarReporte,
              child: _generando
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Generar nuevo reporte',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const NavegacionRol(rol: RolApp.admin, actual: 1),
    );
  }

  Widget _buildTendencia() {
    final tendencia = (_resumen?['tendencia'] as List<dynamic>?) ?? [];
    final hayDatos = tendencia.any((punto) => punto['porcentaje_primera'] != null);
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
          tituloSeccion('Tendencia de calidad'),
          const SizedBox(height: 4),
          Text(_subtituloTendencia, style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
          const SizedBox(height: 16),
          if (hayDatos)
            GraficoTendencia(
              valores: [for (final punto in tendencia) punto['porcentaje_primera'] as int?],
              etiquetas: [for (final punto in tendencia) punto['etiqueta'] as String],
              color: AppColors.admin,
            )
          else
            const SizedBox(
              height: 120,
              child: Center(
                child: Text('Sin inspecciones en este periodo',
                    style: TextStyle(fontSize: 13, color: AppColors.textoSecundario)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResumen() {
    final resumen = _resumen?['resumen'];
    return Row(
      children: [
        _buildCajaResumen('${resumen?['primera'] ?? 0} u.', 'Primera', AppColors.primeraCalidad, AppColors.primeraFondo),
        const SizedBox(width: 12),
        _buildCajaResumen('${resumen?['segunda'] ?? 0} u.', 'Segunda', AppColors.segundaCalidad, AppColors.segundaFondo),
        const SizedBox(width: 12),
        _buildCajaResumen('${resumen?['tercera'] ?? 0} u.', 'Tercera', AppColors.terceraCalidad, AppColors.terceraFondo),
      ],
    );
  }

  Widget _buildCajaResumen(String valor, String etiqueta, Color color, Color fondo) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(valor, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 2),
            Text(etiqueta, style: TextStyle(fontSize: 12, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildReporte(Map<String, dynamic> reporte) {
    final descargando = _descargando == reporte['id'];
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
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.adminFondo, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.description_outlined, color: AppColors.admin, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${reporte['tipo']} · ${reporte['rango']}',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
                const SizedBox(height: 2),
                Text('Generado ${reporte['dia']} ${reporte['hora']}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
              ],
            ),
          ),
          descargando
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: AppColors.admin, strokeWidth: 2))
              : IconButton(
                  icon: const Icon(Icons.download_outlined, color: AppColors.admin),
                  onPressed: _descargando == null ? () => _descargar(reporte) : null,
                ),
        ],
      ),
    );
  }
}
