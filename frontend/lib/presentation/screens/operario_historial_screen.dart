import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/api_service.dart';
import '../widgets/navegacion_rol.dart';
import '../widgets/veridex_ui.dart';

// Todas las inspecciones del operario ("Ver historial" en su panel)
class OperarioHistorialScreen extends StatefulWidget {
  const OperarioHistorialScreen({super.key});

  @override
  State<OperarioHistorialScreen> createState() => _OperarioHistorialScreenState();
}

class _OperarioHistorialScreenState extends State<OperarioHistorialScreen> {
  List<dynamic>? _inspecciones;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final inspecciones = await ApiService().getOperarioHistorial();
      if (mounted) setState(() => _inspecciones = inspecciones);
    } catch (e) {
      if (!mounted) return;
      setState(() => _inspecciones = []);
      manejarErrorApi(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inspecciones = _inspecciones;
    return Scaffold(
      backgroundColor: AppColors.fondoApp,
      appBar: const VeridexAppBar(titulo: 'Historial', rol: RolApp.operario),
      body: inspecciones == null
          ? cargando(RolApp.operario)
          : RefreshIndicator(
              color: AppColors.operario,
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  if (inspecciones.isEmpty)
                    const EstadoVacio(icono: Icons.history, mensaje: 'Aún no has escaneado productos')
                  else
                    for (var i = 0; i < inspecciones.length; i++) ...[
                      // Separador por día: HOY, AYER, 12 OCT...
                      if (i == 0 || inspecciones[i]['dia'] != inspecciones[i - 1]['dia'])
                        Padding(
                          padding: EdgeInsets.only(bottom: 8, top: i == 0 ? 0 : 12),
                          child: Text(
                            (inspecciones[i]['dia'] as String).toUpperCase(),
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textoSecundario),
                          ),
                        ),
                      TarjetaInspeccion(
                        inspeccion: inspecciones[i],
                        subtitulo: '${inspecciones[i]['linea']} · ${inspecciones[i]['hora']}',
                        onTap: () async {
                          await Navigator.pushNamed(context, AppRoutes.operarioResultado,
                              arguments: {'inspeccion': inspecciones[i]});
                          _cargar();
                        },
                      ),
                    ],
                ],
              ),
            ),
      bottomNavigationBar: const NavegacionRol(rol: RolApp.operario, actual: 0),
    );
  }
}
