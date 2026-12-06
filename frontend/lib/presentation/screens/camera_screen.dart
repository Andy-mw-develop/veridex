import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../../core/theme/app_theme.dart';
import '../../core/routes/app_routes.dart';
import '../../data/services/api_service.dart';
import '../widgets/veridex_ui.dart';
import '../../main.dart'; // Para acceder a la lista global 'cameras'

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  bool _isCameraInitialized = false;
  bool _isFlashOn = false;
  bool _isCapturing = false;

  // Productos que el operario puede elegir; el último elegido se recuerda mientras la app esté abierta
  List<dynamic> _productos = [];
  static int? _productoId;

  @override
  void initState() {
    super.initState();
    _initCamera();
    _cargarProductos();
  }

  Future<void> _cargarProductos() async {
    try {
      final productos = await ApiService().getProductos();
      if (!mounted) return;
      setState(() {
        _productos = productos;
        // Si el producto recordado ya no está activo se descarta; si solo hay uno, se elige solo
        if (!productos.any((p) => p['id'] == _productoId)) _productoId = null;
        if (productos.length == 1) _productoId = productos.first['id'];
      });
    } catch (e) {
      // Sin la lista se puede seguir: el backend usa el único producto registrado
      debugPrint("Error cargando productos: $e");
    }
  }

  Future<void> _initCamera() async {
    if (cameras.isEmpty) return;

    // Seleccionamos la cámara principal (trasera)
    _controller = CameraController(
      cameras[0],
      ResolutionPreset.veryHigh, // 1080p: los daños pequeños se ven mejor (720p perdía detalle)
      enableAudio: false,
    );

    try {
      await _controller!.initialize();
      if (mounted) {
        setState(() => _isCameraInitialized = true);
      }
    } catch (e) {
      debugPrint("Error inicializando cámara: $e");
    }
  }

  // Función para encender/apagar la linterna (Flash)
  Future<void> _toggleFlash() async {
    if (_controller == null || !_isCameraInitialized) return;
    try {
      if (_isFlashOn) {
        await _controller!.setFlashMode(FlashMode.off);
        setState(() => _isFlashOn = false);
      } else {
        await _controller!.setFlashMode(FlashMode.torch); // Linterna continua
        setState(() => _isFlashOn = true);
      }
    } catch (e) {
      debugPrint("Error al cambiar el flash: $e");
    }
  }

  // Toma la foto, la envía al backend para que la IA la analice y abre el resultado
  Future<void> _capturar() async {
    if (_controller == null || !_isCameraInitialized) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay una cámara disponible en este dispositivo'),
          backgroundColor: AppColors.terceraCalidad,
        ),
      );
      return;
    }
    if (_isCapturing) return;
    if (_productos.isNotEmpty && _productoId == null) {
      mostrarMensaje(context, 'Elige el producto que vas a inspeccionar');
      return;
    }

    setState(() => _isCapturing = true);
    try {
      final XFile foto = await _controller!.takePicture();

      // Apagamos la linterna antes de salir de la cámara
      if (_isFlashOn) {
        await _controller!.setFlashMode(FlashMode.off);
        _isFlashOn = false;
      }
      final inspeccion = await ApiService().analizarImagen(foto.path, productoId: _productoId);
      if (!mounted) return;
      Navigator.pushNamed(
        context,
        AppRoutes.operarioResultado,
        arguments: {'inspeccion': inspeccion, 'imagenPath': foto.path},
      );
    } on CameraException catch (e) {
      debugPrint("Error al capturar la imagen: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo capturar la imagen, intenta de nuevo'),
          backgroundColor: AppColors.terceraCalidad,
        ),
      );
    } catch (e) {
      // Errores del análisis (sin conexión, modelo no disponible...)
      if (mounted) manejarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  @override
  void dispose() {
    // Es vital apagar la cámara y el flash al salir de la pantalla
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Fondo negro mientras carga la cámara
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Escanear producto',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              _isFlashOn ? Icons.flash_on : Icons.flash_off, 
              color: Colors.white
            ),
            onPressed: _toggleFlash, // Conectado a la lógica del flash
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // 1. Video en vivo de la cámara
          SizedBox(
            width: double.infinity,
            height: double.infinity,
            child: _isCameraInitialized
                ? CameraPreview(_controller!) // Muestra lo que ve el lente
                : const Center(
                    child: CircularProgressIndicator(color: AppColors.operario),
                  ),
          ),

          // 2. Overlay de la interfaz (textos y controles; la cámara se ve completa, sin marco)
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 60),
                const Text(
                  'Acerca la cámara al producto',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
                if (_productos.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildSelectorProducto(),
                ],
                const Spacer(),

                // Indicador de análisis de IA
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.operario.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.operario),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 12,
                        height: 12,
                        child: _isCapturing
                            ? const CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(AppColors.operario),
                              )
                            : const Icon(Icons.center_focus_strong, size: 12, color: AppColors.operario),
                      ),
                      const SizedBox(width: 8),
                      Text(_isCapturing ? 'Analizando...' : 'Listo para analizar',
                          style: const TextStyle(color: AppColors.operario, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    'La IA analiza el empaque en tiempo real y determina su categoría de calidad',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 32),

                // Botón de captura manual
                GestureDetector(
                  onTap: _capturar,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                    ),
                    child: Center(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          color: AppColors.operario,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 28),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Toca el botón para capturar y analizar',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Selector del producto que se está inspeccionando (mismo estilo que el indicador de la IA)
  Widget _buildSelectorProducto() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.operario),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _productoId,
          hint: const Text('Elige el producto', style: TextStyle(color: Colors.white70)),
          dropdownColor: Colors.black87,
          iconEnabledColor: AppColors.operario,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          items: [
            for (final p in _productos)
              DropdownMenuItem<int>(value: p['id'], child: Text(p['nombre'])),
          ],
          onChanged: _isCapturing ? null : (id) => setState(() => _productoId = id),
        ),
      ),
    );
  }
}