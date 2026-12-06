import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/api_service.dart';
import '../widgets/navegacion_rol.dart';
import '../widgets/veridex_ui.dart';

class OperarioCorreccionScreen extends StatefulWidget {
  const OperarioCorreccionScreen({super.key});

  @override
  State<OperarioCorreccionScreen> createState() => _OperarioCorreccionScreenState();
}

class _OperarioCorreccionScreenState extends State<OperarioCorreccionScreen> {
  bool? _esCorrecto; // true: Es correcto, false: Está mal
  String? _errorSeleccionado;
  final TextEditingController _comentarioController = TextEditingController();

  bool _enviando = false;

  // Texto de cada opción -> valor que acepta la base (CHECK de la tabla correcciones)
  final Map<String, String> _tiposError = {
    'Debería ser Primera calidad': 'deberia_ser_primera',
    'Debería ser Tercera calidad': 'deberia_ser_tercera',
    'No detectó el defecto real': 'no_detecto_defecto',
    'Falso positivo (no hay defecto)': 'falso_positivo',
  };

  List<String> get _opcionesError => _tiposError.keys.toList();

  @override
  void dispose() {
    _comentarioController.dispose();
    super.dispose();
  }

  Future<void> _enviarCorreccion(Map<String, dynamic> inspeccion) async {
    // Si indicó que está mal y no seleccionó un error, no hacemos nada
    if (_esCorrecto == false && _errorSeleccionado == null) return;

    setState(() => _enviando = true);
    try {
      await ApiService().enviarCorreccion(
        inspeccion['id'],
        iaCorrecta: _esCorrecto == true,
        tipoError: _esCorrecto == false ? _tiposError[_errorSeleccionado] : null,
        comentario: _esCorrecto == false ? _comentarioController.text.trim() : null,
      );
      if (!mounted) return;
      mostrarMensaje(context, 'Corrección enviada al supervisor', error: false);
      // Regresa al dashboard del operario tras enviar
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (mounted) manejarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Inspección que se está corrigiendo (llega desde la pantalla de resultado)
    final inspeccion = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    // Determinamos si el botón de enviar debe estar activo
    final bool canSubmit = inspeccion != null &&
        !_enviando &&
        (_esCorrecto == true || (_esCorrecto == false && _errorSeleccionado != null));

    return Scaffold(
      backgroundColor: AppColors.fondoApp,
      appBar: AppBar(
        backgroundColor: AppColors.operario,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Corregir veredicto', style: TextStyle(color: Colors.white, fontSize: 18)),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Resumen del veredicto actual
            Text(inspeccion?['producto'] ?? 'Sin inspección seleccionada', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
            const SizedBox(height: 4),
            Text(
              'Veredicto de la IA: ${inspeccion?['categoria']?['nombre'] ?? '--'} - ${inspeccion?['confianza'] ?? 0}% confianza',
              style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario),
            ),
            const SizedBox(height: 24),

            // Pregunta principal
            const Text('¿El veredicto de la IA es correcto?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
            const SizedBox(height: 16),
            
            // Botones de selección múltiple (Toggle)
            Row(
              children: [
                Expanded(
                  child: _buildToggleButton(
                    title: 'Es correcto',
                    icon: Icons.check,
                    isSelected: _esCorrecto == true,
                    activeColor: AppColors.primeraCalidad,
                    onTap: () => setState(() {
                      _esCorrecto = true;
                      _errorSeleccionado = null; // Limpiamos errores si dice que está bien
                    }),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildToggleButton(
                    title: 'Está mal',
                    icon: Icons.close,
                    isSelected: _esCorrecto == false,
                    activeColor: AppColors.terceraCalidad,
                    onTap: () => setState(() => _esCorrecto = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Formulario condicional (Solo se muestra si selecciona "Está mal")
            if (_esCorrecto == false) ...[
              const Text('Selecciona el error del modelo', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
              const SizedBox(height: 4),
              const Text('Obligatorio antes de enviar', style: TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
              const SizedBox(height: 16),
              
              // Lista de opciones de error
              RadioGroup<String>(
                groupValue: _errorSeleccionado,
                onChanged: (value) {
                  setState(() {
                    _errorSeleccionado = value;
                  });
                },
                child: Column(
                  children: _opcionesError.map((opcion) => _buildErrorRadio(opcion)).toList(),
                ),
              ),
              const SizedBox(height: 24),

              // Campo de comentario
              const Text('Comentario (opcional)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
              const SizedBox(height: 8),
              TextField(
                controller: _comentarioController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Describe lo que observas...',
                  hintStyle: const TextStyle(color: AppColors.textoTenue),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.borde),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.borde),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Mensaje de advertencia si intenta enviar sin seleccionar
              if (_errorSeleccionado == null)
                Row(
                  children: const [
                    Icon(Icons.info_outline, color: AppColors.terceraCalidad, size: 16),
                    SizedBox(width: 8),
                    Text('Selecciona un error antes de enviar', style: TextStyle(color: AppColors.terceraCalidad, fontSize: 12)),
                  ],
                ),
              const SizedBox(height: 24),
            ],

            // Botón de Enviar
            ElevatedButton(
              onPressed: canSubmit ? () => _enviarCorreccion(inspeccion) : null, // Se deshabilita si no cumple condiciones
              style: ElevatedButton.styleFrom(
                backgroundColor: canSubmit ? AppColors.operario : AppColors.borde,
              ),
              child: _enviando
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(
                'Enviar corrección',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: canSubmit ? Colors.white : AppColors.textoSecundario,
                ),
              ),
            ),
          ],
        ),
      ),
      
      // Barra inferior
      // 'Escanear' activo porque estamos en el flujo de captura
      bottomNavigationBar: const NavegacionRol(rol: RolApp.operario, actual: 1),
    );
  }

  // Widget para los botones grandes de "Es correcto" / "Está mal"
  Widget _buildToggleButton({required String title, required IconData icon, required bool isSelected, required Color activeColor, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withValues(alpha: 0.1) : Colors.white,
          border: Border.all(color: isSelected ? activeColor : AppColors.borde, width: isSelected ? 2 : 1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? activeColor : AppColors.textoSecundario, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? activeColor : AppColors.textoSecundario,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget para las opciones de radio (el valor seleccionado lo maneja el RadioGroup)
  Widget _buildErrorRadio(String title) {
    return Theme(
      data: Theme.of(context).copyWith(
        unselectedWidgetColor: AppColors.textoSecundario,
      ),
      child: RadioListTile<String>(
        title: Text(title, style: const TextStyle(fontSize: 14, color: AppColors.textoPrincipal)),
        value: title,
        activeColor: AppColors.operario,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }
}