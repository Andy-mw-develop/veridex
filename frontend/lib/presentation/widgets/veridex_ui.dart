// Componentes visuales compartidos por las pantallas (colores y estilos de la guía de estilo)
import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/api_service.dart';
import '../../data/services/session_service.dart';

// ==========================================
// ROLES
// ==========================================

enum RolApp { admin, operario, supervisor }

extension RolAppEstilo on RolApp {
  Color get color => switch (this) {
        RolApp.admin => AppColors.admin,
        RolApp.operario => AppColors.operario,
        RolApp.supervisor => AppColors.supervisor,
      };

  Color get fondo => switch (this) {
        RolApp.admin => AppColors.adminFondo,
        RolApp.operario => AppColors.operarioFondo,
        RolApp.supervisor => AppColors.supervisorFondo,
      };

  String get etiqueta => switch (this) {
        RolApp.admin => 'Administrador',
        RolApp.operario => 'Operario',
        RolApp.supervisor => 'Supervisor',
      };
}

// Los ids de rol vienen de la tabla roles (1 Administrador, 2 Operario, 3 Supervisor)
RolApp rolDesdeId(int? rolId) => switch (rolId) {
      1 => RolApp.admin,
      3 => RolApp.supervisor,
      _ => RolApp.operario,
    };

RolApp get rolSesion => rolDesdeId(SessionService.rolId);

// ==========================================
// CALIDAD
// ==========================================

Color colorCalidad(int? nivel) => switch (nivel) {
      1 => AppColors.primeraCalidad,
      2 => AppColors.segundaCalidad,
      3 => AppColors.terceraCalidad,
      _ => AppColors.textoSecundario,
    };

Color fondoCalidad(int? nivel) => switch (nivel) {
      1 => AppColors.primeraFondo,
      2 => AppColors.segundaFondo,
      3 => AppColors.terceraFondo,
      _ => AppColors.fondoApp,
    };

// 'Primera calidad' -> 'Primera'
String nombreCortoCalidad(Map<String, dynamic>? categoria) =>
    (categoria?['nombre'] as String? ?? 'Sin categoría').replaceFirst(' calidad', '');

// Estado de la inspección en la base -> texto y color para la app
({String texto, Color color, Color fondo}) estadoInspeccion(String? estado) => switch (estado) {
      'validado' => (texto: 'Validado', color: AppColors.primeraCalidad, fondo: AppColors.primeraFondo),
      'rechazado' => (texto: 'Rechazado', color: AppColors.terceraCalidad, fondo: AppColors.terceraFondo),
      'pendiente' => (texto: 'Pendiente', color: AppColors.segundaCalidad, fondo: AppColors.segundaFondo),
      _ => (texto: 'Sin revisar', color: AppColors.textoSecundario, fondo: AppColors.fondoApp),
    };

// '2026-10-19T10:42:00-05:00' -> 'Hace 2 min'
String haceCuanto(String? fechaIso) {
  final fecha = fechaIso == null ? null : DateTime.tryParse(fechaIso);
  if (fecha == null) return '';
  final diferencia = DateTime.now().difference(fecha);
  if (diferencia.inMinutes < 1) return 'Hace un momento';
  if (diferencia.inMinutes < 60) return 'Hace ${diferencia.inMinutes} min';
  if (diferencia.inHours < 24) return 'Hace ${diferencia.inHours} h';
  return 'Hace ${diferencia.inDays} d';
}

// ==========================================
// ERRORES DE LA API
// ==========================================

void mostrarMensaje(BuildContext context, String mensaje, {bool error = true}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(mensaje),
      backgroundColor: error ? AppColors.terceraCalidad : AppColors.primeraCalidad,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

// Sesión vencida -> vuelve al login; cualquier otro error -> mensaje
void manejarErrorApi(BuildContext context, Object error) {
  if (!context.mounted) return;
  if (error is SesionExpiradaException) {
    mostrarMensaje(context, error.mensaje);
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
    return;
  }
  mostrarMensaje(context, error is ApiException ? error.mensaje : 'Ocurrió un error inesperado');
}

// ==========================================
// ENCABEZADOS
// ==========================================

// Etiqueta blanca con el rol (esquina superior de cada pantalla)
class EtiquetaRol extends StatelessWidget {
  final RolApp rol;
  const EtiquetaRol({super.key, required this.rol});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(rol.etiqueta, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}

// AppBar de las pantallas internas: flecha atrás, título y etiqueta del rol
class VeridexAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String titulo;
  final RolApp rol;
  final VoidCallback? alVolver;

  const VeridexAppBar({super.key, required this.titulo, required this.rol, this.alVolver});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final puedeVolver = alVolver != null || Navigator.canPop(context);
    return AppBar(
      backgroundColor: rol.color,
      automaticallyImplyLeading: false,
      leading: puedeVolver
          ? IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: alVolver ?? () => Navigator.pop(context),
            )
          : null,
      title: Text(titulo, style: const TextStyle(color: Colors.white, fontSize: 18)),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Center(child: EtiquetaRol(rol: rol)),
        ),
      ],
    );
  }
}

// Encabezado grande de los paneles (dashboard) con saludo y campana de notificaciones
class EncabezadoPanel extends StatelessWidget {
  final RolApp rol;
  final String titulo;

  const EncabezadoPanel({super.key, required this.rol, required this.titulo});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 60, left: 24, right: 24, bottom: 24),
      decoration: BoxDecoration(color: rol.color),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EtiquetaRol(rol: rol),
                const SizedBox(height: 12),
                Text(
                  titulo,
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontFamily: 'Manrope', fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hola, ${SessionService.nombre}',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.white),
            onPressed: () => mostrarNotificaciones(context, rol),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// TARJETAS Y ETIQUETAS
// ==========================================

// Tarjeta de indicador (KPI) de los paneles
class TarjetaIndicador extends StatelessWidget {
  final String valor;
  final String etiqueta;
  final Color color;

  const TarjetaIndicador({super.key, required this.valor, required this.etiqueta, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borde),
      ),
      child: Column(
        children: [
          Text(valor, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(etiqueta, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: AppColors.textoSecundario)),
        ],
      ),
    );
  }
}

// Etiqueta de color (Primera / Segunda / Tercera, Validado, etc.)
class EtiquetaEstado extends StatelessWidget {
  final String texto;
  final Color color;
  final Color? fondo;

  const EtiquetaEstado({super.key, required this.texto, required this.color, this.fondo});

  factory EtiquetaEstado.calidad(Map<String, dynamic>? categoria, {Key? key}) {
    final nivel = categoria?['nivel'] as int?;
    return EtiquetaEstado(key: key, texto: nombreCortoCalidad(categoria), color: colorCalidad(nivel), fondo: fondoCalidad(nivel));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: fondo ?? color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color),
      ),
      child: Text(texto, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }
}

// Círculo con las iniciales del usuario
class AvatarIniciales extends StatelessWidget {
  final String iniciales;
  final Color color;
  final Color fondo;
  final double tamano;

  const AvatarIniciales({super.key, required this.iniciales, required this.color, required this.fondo, this.tamano = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(color: fondo, shape: BoxShape.circle),
      child: Center(
        child: Text(
          iniciales,
          style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: tamano * 0.35),
        ),
      ),
    );
  }
}

String inicialesDe(String nombre) {
  final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2);
  return partes.map((p) => p[0].toUpperCase()).join();
}

// Tarjeta con acento de estado: barra de color a la izquierda (resultados de inspección)
class TarjetaInspeccion extends StatelessWidget {
  final Map<String, dynamic> inspeccion;
  final String subtitulo;
  final Widget? trailing;
  final Widget? debajo;
  final VoidCallback? onTap;

  const TarjetaInspeccion({
    super.key,
    required this.inspeccion,
    required this.subtitulo,
    this.trailing,
    this.debajo,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = colorCalidad(inspeccion['categoria']?['nivel'] as int?);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borde),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: color),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(inspeccion['producto'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
                              const SizedBox(height: 4),
                              Text(subtitulo, style: const TextStyle(fontSize: 12, color: AppColors.textoSecundario)),
                              if (debajo != null) ...[const SizedBox(height: 8), debajo!],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        trailing ?? EtiquetaEstado.calidad(inspeccion['categoria']),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Mensaje cuando todavía no hay datos en la base
class EstadoVacio extends StatelessWidget {
  final IconData icono;
  final String mensaje;

  const EstadoVacio({super.key, required this.icono, required this.mensaje});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borde),
      ),
      child: Column(
        children: [
          Icon(icono, color: AppColors.textoTenue, size: 32),
          const SizedBox(height: 8),
          Text(mensaje, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.textoSecundario)),
        ],
      ),
    );
  }
}

// Chip de filtro (Todos / Primera / Segunda...)
class ChipFiltro extends StatelessWidget {
  final String texto;
  final bool seleccionado;
  final Color color;
  final VoidCallback onTap;

  const ChipFiltro({super.key, required this.texto, required this.seleccionado, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: seleccionado ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: seleccionado ? color : AppColors.borde),
        ),
        child: Text(
          texto,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: seleccionado ? Colors.white : AppColors.textoPrincipal,
          ),
        ),
      ),
    );
  }
}

// Campo de búsqueda con el estilo de los formularios
class CampoBusqueda extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;

  const CampoBusqueda({super.key, required this.hint, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      decoration: decoracionCampo(hint).copyWith(
        prefixIcon: const Icon(Icons.search, color: AppColors.textoSecundario),
        fillColor: Colors.white,
      ),
    );
  }
}

InputDecoration decoracionCampo(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textoTenue),
    filled: true,
    fillColor: AppColors.fondoApp,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.borde),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.borde),
    ),
  );
}

Widget tituloSeccion(String texto) => Text(
      texto,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textoPrincipal),
    );

// Rueda de carga en el color del rol
Widget cargando(RolApp rol) => Center(child: CircularProgressIndicator(color: rol.color));

// ==========================================
// NOTIFICACIONES
// ==========================================

Future<void> mostrarNotificaciones(BuildContext context, RolApp rol) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.fondoApp,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _HojaNotificaciones(rol: rol),
  );
}

class _HojaNotificaciones extends StatefulWidget {
  final RolApp rol;
  const _HojaNotificaciones({required this.rol});

  @override
  State<_HojaNotificaciones> createState() => _HojaNotificacionesState();
}

class _HojaNotificacionesState extends State<_HojaNotificaciones> {
  List<dynamic>? _notificaciones;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final api = ApiService();
    try {
      final data = await api.getNotificaciones();
      if (!mounted) return;
      setState(() => _notificaciones = data['notificaciones']);
      if ((data['no_leidas'] ?? 0) > 0) await api.marcarNotificacionesLeidas();
    } catch (e) {
      if (!mounted) return;
      setState(() => _notificaciones = []);
      manejarErrorApi(context, e);
    }
  }

  IconData _icono(String? tipo) => switch (tipo) {
        'alerta' => Icons.warning_amber_rounded,
        'validado' => Icons.check_circle_outline,
        'rechazado' => Icons.cancel_outlined,
        _ => Icons.notifications_none,
      };

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (context, controlador) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.borde, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            tituloSeccion('Notificaciones'),
            const SizedBox(height: 16),
            Expanded(
              child: _notificaciones == null
                  ? cargando(widget.rol)
                  : _notificaciones!.isEmpty
                      ? ListView(
                          controller: controlador,
                          children: const [
                            EstadoVacio(icono: Icons.notifications_none, mensaje: 'No tienes notificaciones'),
                          ],
                        )
                      : ListView.builder(
                          controller: controlador,
                          itemCount: _notificaciones!.length,
                          itemBuilder: (context, i) {
                            final n = _notificaciones![i];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: n['leida'] == true ? AppColors.borde : widget.rol.color),
                              ),
                              child: Row(
                                children: [
                                  Icon(_icono(n['tipo']), color: widget.rol.color),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(n['mensaje'] ?? '',
                                        style: const TextStyle(fontSize: 13, color: AppColors.textoPrincipal)),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('${n['dia']} ${n['hora']}',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textoSecundario)),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
