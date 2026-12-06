import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../data/services/api_service.dart';
import '../widgets/navegacion_rol.dart';
import '../widgets/veridex_ui.dart';

// Errores de la IA que reportaron los operarios y en qué quedó cada uno
class SupervisorHistorialScreen extends StatefulWidget {
  const SupervisorHistorialScreen({super.key});

  @override
  State<SupervisorHistorialScreen> createState() => _SupervisorHistorialScreenState();
}

class _SupervisorHistorialScreenState extends State<SupervisorHistorialScreen> {
  // Filtro por categoría que dio la IA (nivel 1, 2, 3); null = todas
  static const _filtros = <int?, String>{null: 'Todas', 1: 'Primera', 2: 'Segunda', 3: 'Tercera'};

  List<dynamic>? _errores;
  int? _nivel;
  String _texto = '';
  Timer? _espera;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _espera?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final errores = await ApiService().getHistorialErrores(nivel: _nivel, texto: _texto);
      if (mounted) setState(() => _errores = errores);
    } catch (e) {
      if (!mounted) return;
      setState(() => _errores = []);
      manejarErrorApi(context, e);
    }
  }

  // Espera a que el usuario deje de escribir antes de buscar
  void _buscar(String texto) {
    _texto = texto;
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 400), _cargar);
  }

  void _filtrar(int? nivel) {
    setState(() {
      _nivel = nivel;
      _errores = null;
    });
    _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final errores = _errores;
    return Scaffold(
      backgroundColor: AppColors.fondoApp,
      appBar: const VeridexAppBar(titulo: 'Historial de errores', rol: RolApp.supervisor),
      body: RefreshIndicator(
        color: AppColors.supervisor,
        onRefresh: _cargar,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            CampoBusqueda(hint: 'Buscar producto u operario', onChanged: _buscar),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final filtro in _filtros.entries)
                    ChipFiltro(
                      texto: filtro.value,
                      seleccionado: _nivel == filtro.key,
                      color: AppColors.supervisor,
                      onTap: () => _filtrar(filtro.key),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (errores == null)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: CircularProgressIndicator(color: AppColors.supervisor)),
              )
            else if (errores.isEmpty)
              const EstadoVacio(icono: Icons.history, mensaje: 'No hay errores de la IA reportados')
            else
              for (var i = 0; i < errores.length; i++) ...[
                // Separador por día: HOY, AYER, 12 OCT...
                if (i == 0 || errores[i]['dia'] != errores[i - 1]['dia'])
                  Padding(
                    padding: EdgeInsets.only(bottom: 8, top: i == 0 ? 0 : 12),
                    child: Text(
                      (errores[i]['dia'] as String).toUpperCase(),
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textoSecundario),
                    ),
                  ),
                _buildError(errores[i]),
              ],
          ],
        ),
      ),
      bottomNavigationBar: const NavegacionRol(rol: RolApp.supervisor, actual: 2),
    );
  }

  Widget _buildError(Map<String, dynamic> error) {
    final estado = estadoInspeccion(error['estado']);
    final nivel = error['categoria']?['nivel'] as int?;
    return TarjetaInspeccion(
      inspeccion: error,
      subtitulo: '${error['operario']} · ${error['hora']}',
      trailing: EtiquetaEstado(texto: estado.texto, color: estado.color, fondo: estado.fondo),
      debajo: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          _etiquetaPequena('IA: ${nombreCortoCalidad(error['categoria'])}', colorCalidad(nivel), fondoCalidad(nivel)),
          _etiquetaPequena(error['tipo_error_texto'] ?? '', AppColors.textoSecundario, AppColors.fondoApp),
        ],
      ),
      // Las pendientes se pueden validar desde aquí
      onTap: error['estado'] == 'pendiente'
          ? () async {
              await Navigator.pushNamed(context, AppRoutes.supervisorValidar, arguments: error['id']);
              _cargar();
            }
          : null,
    );
  }

  Widget _etiquetaPequena(String texto, Color color, Color fondo) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(10)),
      child: Text(texto, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
    );
  }
}
