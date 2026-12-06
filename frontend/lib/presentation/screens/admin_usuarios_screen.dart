import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/api_service.dart';
import '../../data/services/session_service.dart';
import '../widgets/navegacion_rol.dart';
import '../widgets/veridex_ui.dart';

class AdminUsuariosScreen extends StatefulWidget {
  const AdminUsuariosScreen({super.key});

  @override
  State<AdminUsuariosScreen> createState() => _AdminUsuariosScreenState();
}

class _AdminUsuariosScreenState extends State<AdminUsuariosScreen> {
  final _api = ApiService();

  // Filtro por rol: null = todos; los ids vienen de la tabla roles
  static const _filtros = <int?, String>{null: 'Todos', 1: 'Administradores', 3: 'Supervisores', 2: 'Operarios'};

  List<dynamic> _usuarios = [];
  List<dynamic> _roles = [];
  bool _cargando = true;
  int? _filtroRol;
  String _busqueda = '';
  final Set<int> _actualizando = {};

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final data = await _api.getUsuarios();
      if (!mounted) return;
      setState(() {
        _usuarios = data['usuarios'];
        _roles = data['roles'];
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _cargando = false);
      manejarErrorApi(context, e);
    }
  }

  List<dynamic> get _filtrados {
    final texto = _busqueda.toLowerCase();
    return _usuarios.where((u) {
      if (_filtroRol != null && u['rol_id'] != _filtroRol) return false;
      if (texto.isEmpty) return true;
      return (u['nombre'] as String).toLowerCase().contains(texto) || (u['correo'] as String).toLowerCase().contains(texto);
    }).toList();
  }

  Future<void> _cambiarEstado(Map<String, dynamic> usuario, bool activo) async {
    setState(() => _actualizando.add(usuario['id']));
    try {
      final actualizado = await _api.cambiarEstadoUsuario(usuario['id'], activo);
      if (!mounted) return;
      setState(() {
        final indice = _usuarios.indexWhere((u) => u['id'] == actualizado['id']);
        if (indice >= 0) _usuarios[indice] = actualizado;
      });
    } catch (e) {
      if (mounted) manejarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _actualizando.remove(usuario['id']));
    }
  }

  Future<void> _nuevoUsuario() async {
    final creado = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _FormularioUsuario(roles: _roles),
    );
    if (creado == null || !mounted) return;
    setState(() {
      _usuarios.add(creado);
      _usuarios.sort((a, b) => (a['nombre'] as String).compareTo(b['nombre'] as String));
    });
    mostrarMensaje(context, 'Usuario ${creado['nombre']} creado', error: false);
  }

  @override
  Widget build(BuildContext context) {
    final filtrados = _filtrados;
    return Scaffold(
      backgroundColor: AppColors.fondoApp,
      appBar: const VeridexAppBar(titulo: 'Usuarios y roles', rol: RolApp.admin),
      body: _cargando
          ? cargando(RolApp.admin)
          : RefreshIndicator(
              color: AppColors.admin,
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
                children: [
                  CampoBusqueda(hint: 'Buscar por nombre o correo', onChanged: (texto) => setState(() => _busqueda = texto)),
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final filtro in _filtros.entries)
                          ChipFiltro(
                            texto: filtro.value,
                            seleccionado: _filtroRol == filtro.key,
                            color: AppColors.admin,
                            onTap: () => setState(() => _filtroRol = filtro.key),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${_usuarios.length} usuarios registrados',
                    style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario),
                  ),
                  const SizedBox(height: 12),
                  if (filtrados.isEmpty)
                    const EstadoVacio(icono: Icons.people_outline, mensaje: 'No hay usuarios que coincidan con la búsqueda')
                  else
                    ...filtrados.map((usuario) => _buildUsuario(usuario)),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _cargando ? null : _nuevoUsuario,
        backgroundColor: AppColors.admin,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      bottomNavigationBar: const NavegacionRol(rol: RolApp.admin, actual: 2),
    );
  }

  Widget _buildUsuario(Map<String, dynamic> usuario) {
    final rol = rolDesdeId(usuario['rol_id']);
    final esYo = usuario['id'] == SessionService.usuario?['id'];
    final actualizando = _actualizando.contains(usuario['id']);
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
          AvatarIniciales(iniciales: usuario['iniciales'] ?? '', color: rol.color, fondo: rol.fondo),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(usuario['nombre'],
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: usuario['activo'] == true ? AppColors.textoPrincipal : AppColors.textoTenue,
                    )),
                Text(usuario['correo'], style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: rol.fondo, borderRadius: BorderRadius.circular(10)),
                  child: Text(usuario['rol'] ?? rol.etiqueta,
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: rol.color)),
                ),
              ],
            ),
          ),
          if (actualizando)
            const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: AppColors.admin, strokeWidth: 2))
          else
            Switch(
              value: usuario['activo'] == true,
              activeThumbColor: Colors.white,
              activeTrackColor: AppColors.primeraCalidad,
              // El administrador no puede desactivarse a sí mismo
              onChanged: esYo ? null : (activo) => _cambiarEstado(usuario, activo),
            ),
        ],
      ),
    );
  }
}

// Formulario para crear un usuario nuevo
class _FormularioUsuario extends StatefulWidget {
  final List<dynamic> roles;
  const _FormularioUsuario({required this.roles});

  @override
  State<_FormularioUsuario> createState() => _FormularioUsuarioState();
}

class _FormularioUsuarioState extends State<_FormularioUsuario> {
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _password = TextEditingController();
  int? _rolId;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_nombre.text.trim().isEmpty || _correo.text.trim().isEmpty || _password.text.isEmpty || _rolId == null) {
      setState(() => _error = 'Completa todos los campos');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final usuario = await ApiService().crearUsuario(
        nombre: _nombre.text.trim(),
        correo: _correo.text.trim(),
        password: _password.text,
        rolId: _rolId!,
      );
      if (mounted) Navigator.pop(context, usuario);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.mensaje);
    } catch (e) {
      if (mounted) manejarErrorApi(context, e);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Widget _etiqueta(String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 16),
        child: Text(texto, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textoPrincipal)),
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
            tituloSeccion('Nuevo usuario'),
            _etiqueta('Nombre completo'),
            TextField(controller: _nombre, textCapitalization: TextCapitalization.words, decoration: decoracionCampo('Nombre y apellido')),
            _etiqueta('Correo electrónico'),
            TextField(controller: _correo, keyboardType: TextInputType.emailAddress, decoration: decoracionCampo('nombre@empresa.com')),
            _etiqueta('Contraseña'),
            TextField(controller: _password, obscureText: true, decoration: decoracionCampo('Mínimo 6 caracteres')),
            _etiqueta('Rol'),
            Wrap(
              children: [
                for (final rol in widget.roles)
                  ChipFiltro(
                    texto: rol['nombre'],
                    seleccionado: _rolId == rol['id'],
                    color: rolDesdeId(rol['id']).color,
                    onTap: () => setState(() => _rolId = rol['id']),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: AppColors.terceraCalidad, fontSize: 12)),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _guardando ? null : _guardar,
              child: _guardando
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Crear usuario', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
