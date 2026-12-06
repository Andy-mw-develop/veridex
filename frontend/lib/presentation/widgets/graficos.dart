// Gráficos dibujados a mano (sin librerías): dona de calidad y línea de tendencia
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

// ==========================================
// DONA DE DISTRIBUCIÓN DE CALIDAD
// ==========================================

class DonaCalidad extends StatelessWidget {
  final int primera;
  final int segunda;
  final int tercera;
  final String textoCentro;
  final String? subtextoCentro;
  final double tamano;

  const DonaCalidad({
    super.key,
    required this.primera,
    required this.segunda,
    required this.tercera,
    required this.textoCentro,
    this.subtextoCentro,
    this.tamano = 110,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tamano,
      height: tamano,
      child: CustomPaint(
        painter: _PintorDona([
          (primera, AppColors.primeraCalidad),
          (segunda, AppColors.segundaCalidad),
          (tercera, AppColors.terceraCalidad),
        ]),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(textoCentro,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
              if (subtextoCentro != null)
                Text(subtextoCentro!, style: const TextStyle(fontSize: 10, color: AppColors.textoSecundario)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PintorDona extends CustomPainter {
  final List<(int, Color)> segmentos;
  _PintorDona(this.segmentos);

  @override
  void paint(Canvas canvas, Size size) {
    const grosor = 12.0;
    final rect = Rect.fromLTWH(grosor / 2, grosor / 2, size.width - grosor, size.height - grosor);
    final pincel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor;

    final total = segmentos.fold<int>(0, (suma, s) => suma + s.$1);
    if (total == 0) {
      // Sin inspecciones: anillo gris
      canvas.drawArc(rect, 0, 2 * math.pi, false, pincel..color = AppColors.borde);
      return;
    }

    var inicio = -math.pi / 2;
    for (final (cantidad, color) in segmentos) {
      if (cantidad == 0) continue;
      final barrido = 2 * math.pi * cantidad / total;
      canvas.drawArc(rect, inicio, barrido, false, pincel..color = color);
      inicio += barrido;
    }
  }

  @override
  bool shouldRepaint(_PintorDona anterior) => anterior.segmentos != segmentos;
}

// Leyenda de la dona: punto de color, nombre y porcentaje
class LeyendaCalidad extends StatelessWidget {
  final String etiqueta;
  final int porcentaje;
  final Color color;

  const LeyendaCalidad({super.key, required this.etiqueta, required this.porcentaje, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textoPrincipal)),
            Text('$porcentaje% del total', style: const TextStyle(fontSize: 10, color: AppColors.textoSecundario)),
          ],
        ),
      ],
    );
  }
}

// ==========================================
// LÍNEA DE TENDENCIA (% de primera calidad)
// ==========================================

class GraficoTendencia extends StatelessWidget {
  // valores: porcentaje 0-100 por punto, o null si ese día no hubo inspecciones
  final List<int?> valores;
  final List<String> etiquetas;
  final Color color;

  const GraficoTendencia({super.key, required this.valores, required this.etiquetas, required this.color});

  @override
  Widget build(BuildContext context) {
    // Mostramos como máximo 7 etiquetas en el eje para que no se amontonen
    final paso = etiquetas.isEmpty ? 1 : (etiquetas.length / 7).ceil();
    return Column(
      children: [
        SizedBox(
          height: 120,
          width: double.infinity,
          child: CustomPaint(painter: _PintorTendencia(valores, color)),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < etiquetas.length; i += paso)
              Text(etiquetas[i], style: const TextStyle(fontSize: 9, color: AppColors.textoSecundario)),
          ],
        ),
      ],
    );
  }
}

class _PintorTendencia extends CustomPainter {
  final List<int?> valores;
  final Color color;
  _PintorTendencia(this.valores, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    const margenSuperior = 20.0;
    final alto = size.height - margenSuperior;

    // Líneas guía al 0%, 50% y 100%
    final guia = Paint()
      ..color = AppColors.borde
      ..strokeWidth = 1;
    for (final fraccion in [0.0, 0.5, 1.0]) {
      final y = margenSuperior + alto * (1 - fraccion);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), guia);
    }

    final puntos = <Offset>[];
    for (var i = 0; i < valores.length; i++) {
      final valor = valores[i];
      if (valor == null) continue;
      final x = valores.length == 1 ? size.width / 2 : size.width * i / (valores.length - 1);
      puntos.add(Offset(x, margenSuperior + alto * (1 - valor / 100)));
    }
    if (puntos.isEmpty) return;

    final linea = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final camino = Path()..moveTo(puntos.first.dx, puntos.first.dy);
    for (final p in puntos.skip(1)) {
      camino.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(camino, linea);

    final relleno = Paint()..color = Colors.white;
    for (final p in puntos) {
      canvas.drawCircle(p, 4, relleno);
      canvas.drawCircle(p, 4, linea);
    }

    // Burbuja con el último valor
    final ultimo = puntos.last;
    final texto = TextPainter(
      text: TextSpan(
        text: '${valores.lastWhere((v) => v != null)}%',
        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final ancho = texto.width + 10;
    final izquierda = (ultimo.dx - ancho / 2).clamp(0.0, size.width - ancho);
    final burbuja = RRect.fromRectAndRadius(
      Rect.fromLTWH(izquierda, (ultimo.dy - 24).clamp(0.0, size.height), ancho, 16),
      const Radius.circular(8),
    );
    canvas.drawRRect(burbuja, Paint()..color = color);
    texto.paint(canvas, Offset(izquierda + 5, burbuja.top + 2));
  }

  @override
  bool shouldRepaint(_PintorTendencia anterior) => anterior.valores != valores || anterior.color != color;
}
