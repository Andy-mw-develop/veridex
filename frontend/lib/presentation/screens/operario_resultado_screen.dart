import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/routes/app_routes.dart';
import '../../data/services/api_service.dart';
import '../widgets/veridex_ui.dart';

// Argumentos: {'inspeccion': Map (de la API), 'imagenPath': String? (foto recién tomada)}
class OperarioResultadoScreen extends StatefulWidget {
  const OperarioResultadoScreen({super.key});

  @override
  State<OperarioResultadoScreen> createState() => _OperarioResultadoScreenState();
}

class _OperarioResultadoScreenState extends State<OperarioResultadoScreen> {
  Map<String, dynamic>? _inspeccion;
  String? _imagePath;
  bool _iniciado = false;
  bool _confirmando = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciado) return;
    _iniciado = true;

    final argumentos = ModalRoute.of(context)?.settings.arguments;
    if (argumentos is Map) {
      _inspeccion = argumentos['inspeccion'] as Map<String, dynamic>?;
      _imagePath = argumentos['imagenPath'] as String?;
    }
    // Desde las listas llega el resumen: pedimos el detalle (defectos, corrección...)
    if (_inspeccion != null && !_inspeccion!.containsKey('defectos')) _cargarDetalle();
  }

  Future<void> _cargarDetalle() async {
    try {
      final detalle = await ApiService().getInspeccion(_inspeccion!['id']);
      if (mounted) setState(() => _inspeccion = detalle);
    } catch (e) {
      if (mounted) manejarErrorApi(context, e);
    }
  }

  // El operario está de acuerdo con la IA: queda pendiente de validación del supervisor
  Future<void> _confirmar() async {
    setState(() => _confirmando = true);
    try {
      await ApiService().enviarCorreccion(_inspeccion!['id'], iaCorrecta: true);
      if (!mounted) return;
      mostrarMensaje(context, 'Resultado confirmado', error: false);
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (mounted) manejarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _confirmando = false);
    }
  }

  Widget _buildFoto() {
    if (_imagePath != null) {
      return kIsWeb ? Image.network(_imagePath!, fit: BoxFit.cover) : Image.file(File(_imagePath!), fit: BoxFit.cover);
    }
    final url = _inspeccion?['imagen_url'] as String?;
    if (url != null) {
      return Image.network(
        ApiService.urlImagen(url),
        headers: ApiService.encabezadosAuth,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, color: Colors.white54),
      );
    }
    return const Center(child: Text('Foto', style: TextStyle(color: Colors.white54, fontSize: 12)));
  }

  @override
  Widget build(BuildContext context) {
    final inspeccion = _inspeccion;
    final categoria = inspeccion?['categoria'] as Map<String, dynamic>?;
    final colorCategoria = colorCalidad(categoria?['nivel'] as int?);
    final confianza = (inspeccion?['confianza'] as num?) ?? 0;
    final defectos = inspeccion?['defectos'] as List<dynamic>?;
    // Solo se puede confirmar o corregir una vez, mientras nadie la haya revisado
    final sinRevisar = inspeccion?['estado'] == 'sin_revisar';
    final estado = estadoInspeccion(inspeccion?['estado']);

    return Scaffold(
      backgroundColor: AppColors.fondoApp,
      appBar: AppBar(
        backgroundColor: AppColors.operario,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Resultado del análisis', style: TextStyle(color: Colors.white, fontSize: 18)),
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Center(
              child: Text('Operario', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: inspeccion == null
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: EstadoVacio(icono: Icons.image_search, mensaje: 'No hay un análisis para mostrar'),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ==========================================
                  // TARJETA DE PRODUCTO ANALIZADO
                  // ==========================================
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.textoPrincipal, // Fondo oscuro para contrastar la foto
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        // Foto tomada
                        Container(
                          width: 80,
                          height: 80,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: AppColors.textoSecundario,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: _buildFoto(),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(inspeccion['producto'] ?? '',
                                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text('Escaneado ${inspeccion['hora']} - ${inspeccion['linea']}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
                              const SizedBox(height: 12),

                              // Etiqueta de calidad
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: colorCategoria,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(categoria?['nombre'] ?? 'Sin categoría',
                                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(height: 12),

                              // Barra de confianza del modelo
                              const Text('Confianza del modelo', style: TextStyle(color: Colors.white70, fontSize: 10)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Expanded(
                                    child: LinearProgressIndicator(
                                      value: confianza / 100,
                                      backgroundColor: Colors.white24,
                                      valueColor: AlwaysStoppedAnimation<Color>(colorCategoria),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('$confianza%',
                                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // ==========================================
                  // DEFECTOS DETECTADOS
                  // ==========================================
                  const Text('Defectos detectados',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
                  const SizedBox(height: 16),
                  if (defectos == null)
                    const LinearProgressIndicator(color: AppColors.operario, backgroundColor: AppColors.borde)
                  else if (defectos.isEmpty)
                    _buildDefectChip('Sin defectos detectados', AppColors.primeraCalidad)
                  else
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final defecto in defectos)
                          _buildDefectChip('${defecto['nombre']} · ${defecto['confianza']}%', AppColors.terceraCalidad),
                      ],
                    ),
                  const SizedBox(height: 32),

                  // ==========================================
                  // LEYENDA DE ESCALA DE CALIDAD
                  // ==========================================
                  const Text('Escala de calidad de la empresa',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildLegendItem('Primera', AppColors.primeraCalidad),
                      _buildLegendItem('Segunda', AppColors.segundaCalidad),
                      _buildLegendItem('Tercera', AppColors.terceraCalidad),
                    ],
                  ),
                  const SizedBox(height: 40),

                  // ==========================================
                  // BOTONES DE ACCIÓN
                  // ==========================================
                  if (sinRevisar) ...[
                    ElevatedButton(
                      onPressed: _confirmando ? null : _confirmar,
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.operario),
                      child: _confirmando
                          ? const SizedBox(
                              width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Confirmar resultado',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                    const SizedBox(height: 16),

                    // Botón Secundario (Outline)
                    OutlinedButton(
                      onPressed: _confirmando
                          ? null
                          : () => Navigator.pushNamed(context, AppRoutes.operarioCorreccion, arguments: inspeccion),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.operario, width: 2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: const Text(
                        'Corregir veredicto',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.operario),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Center(
                      child: Text(
                        '¿La IA se equivocó? Corrige el veredicto para\nayudar a entrenar el modelo con tu observación',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: AppColors.textoSecundario),
                      ),
                    ),
                  ] else
                    // Ya revisada: mostramos en qué estado está
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: estado.fondo,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: estado.color),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Estado: ${estado.texto}',
                              style: TextStyle(color: estado.color, fontWeight: FontWeight.bold)),
                          if (inspeccion['validacion'] != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Clasificación final: ${inspeccion['validacion']['categoria_final']?['nombre'] ?? '--'}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textoPrincipal),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  // Widget auxiliar para los chips de defectos
  Widget _buildDefectChip(String label, Color colorPunto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.borde),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: colorPunto, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: AppColors.textoPrincipal, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // Widget auxiliar para la leyenda de colores
  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
      ],
    );
  }
}
