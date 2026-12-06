import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/api_service.dart';
import '../../data/services/session_service.dart';
import '../widgets/navegacion_rol.dart';
import '../widgets/veridex_ui.dart';

// Perfil del usuario con sesión; el mismo para los tres roles, con el color de cada uno
class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  Map<String, dynamic>? _perfil = SessionService.usuario;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final perfil = await ApiService().getPerfil();
      if (mounted) setState(() => _perfil = perfil);
    } catch (e) {
      if (mounted) manejarErrorApi(context, e);
    }
  }

  // Posición de "Perfil" en la barra inferior de cada rol
  int get _pestanaPerfil => rolSesion == RolApp.operario ? 2 : 3;

  void _cerrarSesion() {
    SessionService.cerrar();
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final rol = rolSesion;
    final nombre = _perfil?['nombre'] as String? ?? '';
    return Scaffold(
      backgroundColor: AppColors.fondoApp,
      appBar: VeridexAppBar(titulo: 'Perfil', rol: rol),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Tarjeta del usuario
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borde),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    AvatarIniciales(
                      iniciales: _perfil?['iniciales'] ?? inicialesDe(nombre),
                      color: rol.color,
                      fondo: rol.fondo,
                      tamano: 56,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(nombre,
                              style: const TextStyle(
                                  fontSize: 18, fontFamily: 'Manrope', fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
                          Text(_perfil?['correo'] ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: rol.fondo, borderRadius: BorderRadius.circular(10)),
                            child: Text(_perfil?['rol'] ?? rol.etiqueta,
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: rol.color)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(color: AppColors.borde, height: 1),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildDato(_perfil?['codigo'] ?? '--', 'Código'),
                    _buildDato(_perfil?['rol'] ?? rol.etiqueta, 'Rol'),
                    _buildDato(_perfil?['miembro_desde'] ?? '--', 'Desde'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Cuenta
          _buildTituloGrupo('Cuenta'),
          _buildOpcion(
            icono: Icons.notifications_none,
            titulo: 'Notificaciones',
            subtitulo: 'Alertas y avisos de calidad',
            color: rol.color,
            onTap: () => mostrarNotificaciones(context, rol),
          ),
          _buildOpcion(
            icono: Icons.shield_outlined,
            titulo: 'Seguridad',
            subtitulo: 'Cambiar contraseña',
            color: rol.color,
            onTap: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.white,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
              builder: (_) => _CambiarPassword(rol: rol),
            ),
          ),
          _buildOpcion(
            icono: Icons.help_outline,
            titulo: 'Ayuda y soporte',
            subtitulo: 'Preguntas frecuentes',
            color: rol.color,
            onTap: _mostrarAyuda,
          ),
          const SizedBox(height: 24),

          // Sesión
          _buildTituloGrupo('Sesión'),
          _buildOpcion(
            icono: Icons.logout,
            titulo: 'Cerrar sesión',
            color: AppColors.terceraCalidad,
            peligro: true,
            onTap: _cerrarSesion,
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text('Veridex · Gestor de Calidad', style: TextStyle(fontSize: 11, color: AppColors.textoTenue)),
          ),
        ],
      ),
      bottomNavigationBar: NavegacionRol(rol: rol, actual: _pestanaPerfil),
    );
  }

  void _mostrarAyuda() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ayuda y soporte'),
        content: const Text(
          '• Si olvidaste tu contraseña, pide al administrador que la restablezca.\n\n'
          '• Si la app no se conecta, verifica que estés en la red de la planta.\n\n'
          '• Si la IA se equivoca, usa "Corregir veredicto": tu corrección ayuda a entrenar el modelo.',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido'))],
      ),
    );
  }

  Widget _buildDato(String valor, String etiqueta) {
    return Expanded(
      child: Column(
        children: [
          Text(valor,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
          const SizedBox(height: 2),
          Text(etiqueta, style: const TextStyle(fontSize: 11, color: AppColors.textoSecundario)),
        ],
      ),
    );
  }

  Widget _buildTituloGrupo(String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(texto.toUpperCase(),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textoSecundario, letterSpacing: 0.5)),
      );

  Widget _buildOpcion({
    required IconData icono,
    required String titulo,
    String? subtitulo,
    required Color color,
    required VoidCallback onTap,
    bool peligro = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borde),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
          child: Icon(icono, color: color, size: 20),
        ),
        title: Text(titulo,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: peligro ? color : AppColors.textoPrincipal)),
        subtitle: subtitulo == null
            ? null
            : Text(subtitulo, style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
        trailing: peligro ? null : const Icon(Icons.chevron_right, color: AppColors.textoTenue),
      ),
    );
  }
}

class _CambiarPassword extends StatefulWidget {
  final RolApp rol;
  const _CambiarPassword({required this.rol});

  @override
  State<_CambiarPassword> createState() => _CambiarPasswordState();
}

class _CambiarPasswordState extends State<_CambiarPassword> {
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _confirmacion = TextEditingController();
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_actual.text.isEmpty || _nueva.text.isEmpty) {
      setState(() => _error = 'Completa todos los campos');
      return;
    }
    if (_nueva.text != _confirmacion.text) {
      setState(() => _error = 'La nueva contraseña y la confirmación no coinciden');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await ApiService().cambiarPassword(_actual.text, _nueva.text);
      if (!mounted) return;
      Navigator.pop(context);
      mostrarMensaje(context, 'Contraseña actualizada', error: false);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } catch (e) {
      if (mounted) manejarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Widget _campo(String etiqueta, TextEditingController controlador) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textoPrincipal)),
            const SizedBox(height: 8),
            TextField(controller: controlador, obscureText: true, decoration: decoracionCampo('••••••••')),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tituloSeccion('Cambiar contraseña'),
            _campo('Contraseña actual', _actual),
            _campo('Nueva contraseña', _nueva),
            _campo('Confirmar nueva contraseña', _confirmacion),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: AppColors.terceraCalidad, fontSize: 12)),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _guardando ? null : _guardar,
              style: ElevatedButton.styleFrom(backgroundColor: widget.rol.color),
              child: _guardando
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Guardar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
