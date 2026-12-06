import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/api_service.dart';
import '../widgets/navegacion_rol.dart';
import '../widgets/veridex_ui.dart';

// Argumento: id de la inspección. Sin argumento (pestaña "Validar") abre la prueba pendiente más reciente.
class SupervisorValidarScreen extends StatefulWidget {
  const SupervisorValidarScreen({super.key});

  @override
  State<SupervisorValidarScreen> createState() => _SupervisorValidarScreenState();
}

class _SupervisorValidarScreenState extends State<SupervisorValidarScreen> {
  final _api = ApiService();
  final _observacion = TextEditingController();

  Map<String, dynamic>? _inspeccion;
  List<dynamic> _categorias = [];
  int? _categoriaFinalId;
  bool _cargando = true;
  bool _iniciado = false;
  String? _enviando; // 'validado' o 'rechazado' mientras se guarda

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_iniciado) return;
    _iniciado = true;
    _cargar(ModalRoute.of(context)?.settings.arguments as int?);
  }

  @override
  void dispose() {
    _observacion.dispose();
    super.dispose();
  }

  Future<void> _cargar(int? inspeccionId) async {
    try {
      final categorias = await _api.getCategorias();
      var id = inspeccionId;
      if (id == null) {
        final pendientes = await _api.getPendientes();
        id = pendientes.isEmpty ? null : pendientes.first['id'];
      }
      final inspeccion = id == null ? null : await _api.getInspeccion(id);
      if (!mounted) return;
      setState(() {
        _categorias = categorias;
        _inspeccion = inspeccion;
        // Se propone la categoría que sugirió el operario; si no sugirió, la de la IA
        _categoriaFinalId = inspeccion?['correccion']?['categoria_sugerida']?['id'] ?? inspeccion?['categoria']?['id'];
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      manejarErrorApi(context, e);
    }
  }

  Future<void> _enviar(String resultado) async {
    if (_categoriaFinalId == null) {
      mostrarMensaje(context, 'Selecciona la clasificación final');
      return;
    }
    setState(() => _enviando = resultado);
    try {
      await _api.validarInspeccion(
        _inspeccion!['id'],
        resultado: resultado,
        categoriaFinalId: _categoriaFinalId!,
        comentario: _observacion.text.trim(),
      );
      if (!mounted) return;
      mostrarMensaje(context, resultado == 'validado' ? 'Clasificación validada' : 'Prueba rechazada', error: false);
      Navigator.pop(context);
    } catch (e) {
      if (mounted) manejarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _enviando = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondoApp,
      appBar: const VeridexAppBar(titulo: 'Validar prueba', rol: RolApp.supervisor),
      body: _cargando
          ? cargando(RolApp.supervisor)
          : _inspeccion == null
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: EstadoVacio(icono: Icons.check_circle_outline, mensaje: 'No hay pruebas por validar'),
                )
              : _buildContenido(_inspeccion!),
      bottomNavigationBar: const NavegacionRol(rol: RolApp.supervisor, actual: 1),
    );
  }

  Widget _buildContenido(Map<String, dynamic> inspeccion) {
    final categoria = inspeccion['categoria'] as Map<String, dynamic>?;
    final colorCategoria = colorCalidad(categoria?['nivel'] as int?);
    final defectos = (inspeccion['defectos'] as List<dynamic>?) ?? [];
    final correccion = inspeccion['correccion'] as Map<String, dynamic>?;
    final pendiente = inspeccion['estado'] == 'pendiente';
    final url = inspeccion['imagen_url'] as String?;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tarjeta oscura con la foto y el veredicto de la IA
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.textoPrincipal, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: AppColors.textoSecundario, borderRadius: BorderRadius.circular(8)),
                  child: url == null
                      ? const Center(child: Text('Foto', style: TextStyle(color: Colors.white54, fontSize: 12)))
                      : Image.network(
                          ApiService.urlImagen(url),
                          headers: ApiService.encabezadosAuth,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined, color: Colors.white54),
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(inspeccion['producto'] ?? '',
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('${inspeccion['operario']} · ${inspeccion['linea']}',
                          style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      Text('Escaneado ${inspeccion['dia']} ${inspeccion['hora']}',
                          style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(color: colorCategoria, borderRadius: BorderRadius.circular(12)),
                            child: Text(categoria?['nombre'] ?? 'Sin categoría',
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 8),
                          Text('${inspeccion['confianza']}% conf.',
                              style: const TextStyle(color: Colors.white70, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Defectos reportados por la IA
          tituloSeccion('Defectos reportados por la IA'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: defectos.isEmpty
                ? [_chip('Sin defectos detectados', AppColors.primeraCalidad)]
                : [for (final d in defectos) _chip('${d['nombre']} · ${d['confianza']}%', AppColors.terceraCalidad)],
          ),

          // Lo que dijo el operario
          if (correccion != null) ...[
            const SizedBox(height: 24),
            tituloSeccion('Revisión del operario'),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: correccion['ia_correcta'] == true ? AppColors.primeraFondo : AppColors.segundaFondo,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    correccion['ia_correcta'] == true
                        ? 'El operario confirmó el veredicto de la IA'
                        : correccion['tipo_error_texto'] ?? 'El operario corrigió el veredicto',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textoPrincipal),
                  ),
                  if (correccion['comentario'] != null) ...[
                    const SizedBox(height: 4),
                    Text('"${correccion['comentario']}"',
                        style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),

          // Decisión del supervisor
          tituloSeccion('Tu decisión'),
          const SizedBox(height: 4),
          const Text('Clasificación final', style: TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final c in _categorias) ...[
                Expanded(child: _opcionCategoria(c)),
                if (c != _categorias.last) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 20),
          const Text('Observación del supervisor (opcional)',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
          const SizedBox(height: 8),
          TextField(
            controller: _observacion,
            maxLines: 3,
            decoration: decoracionCampo('Añade una nota para el operario...').copyWith(fillColor: Colors.white),
          ),
          const SizedBox(height: 24),

          if (!pendiente)
            EstadoVacio(icono: Icons.info_outline, mensaje: 'Esta prueba ya está ${estadoInspeccion(inspeccion['estado']).texto.toLowerCase()}')
          else ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _enviando != null ? null : () => _enviar('rechazado'),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.terceraCalidad, width: 2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: _enviando == 'rechazado'
                        ? const SizedBox(
                            width: 22, height: 22, child: CircularProgressIndicator(color: AppColors.terceraCalidad, strokeWidth: 2))
                        : const Text('Rechazar',
                            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.terceraCalidad)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _enviando != null ? null : () => _enviar('validado'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.supervisor),
                    child: _enviando == 'validado'
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Validar clasificación',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'Validar confirma la clasificación final y la guarda\npara el reentrenamiento del modelo',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textoSecundario),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _opcionCategoria(Map<String, dynamic> categoria) {
    final nivel = categoria['nivel'] as int?;
    final color = colorCalidad(nivel);
    final seleccionada = _categoriaFinalId == categoria['id'];
    return GestureDetector(
      onTap: () => setState(() => _categoriaFinalId = categoria['id']),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: seleccionada ? fondoCalidad(nivel) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: seleccionada ? color : AppColors.borde, width: seleccionada ? 2 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(nombreCortoCalidad(categoria),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: seleccionada ? FontWeight.bold : FontWeight.normal,
                  color: seleccionada ? color : AppColors.textoPrincipal,
                )),
          ],
        ),
      ),
    );
  }

  Widget _chip(String texto, Color colorPunto) {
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
          Container(width: 8, height: 8, decoration: BoxDecoration(color: colorPunto, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(texto, style: const TextStyle(color: AppColors.textoPrincipal, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
