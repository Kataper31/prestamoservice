import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/prestamo.dart';

class ImagenService {
  static Future<List<XFile>> generar(Prestamo p, [Datos? pago]) async {
    final archivos = <XFile>[];
    final filas = pago == null
        ? [
            for (final c in p.cuotas)
              [
                '${c['numero']}',
                fecha(c['vence']),
                dinero(c['monto']),
                dinero(c['pagado'])
              ]
          ]
        : [
            ['Fecha', fecha(pago['fecha'])],
            ['Medio', pago['metodo']],
            ['Importe', dinero(pago['monto'])],
            ['Nota', pago['nota'] ?? '']
          ];
    for (int i = 0; i < filas.length; i += 40) {
      final parte = filas.skip(i).take(40).toList();
      final alto = 410 + parte.length * 56;
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec);
      canvas.drawColor(Colors.white, BlendMode.src);
      const verde = Color(0xff102B50);
      canvas.drawRect(
          const Rect.fromLTWH(0, 0, 1000, 200), Paint()..color = verde);
      void texto(String s, double x, double y,
          {double tam = 27, Color color = verde, double ancho = 900}) {
        final t = TextPainter(
            text: TextSpan(
                text: s,
                style: TextStyle(
                    fontSize: tam, color: color, fontWeight: FontWeight.w600)),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            ellipsis: '…')
          ..layout(maxWidth: ancho);
        t.paint(canvas, Offset(x, y));
        t.dispose();
      }

      texto('PRÉSTAMO RÁPIDO    /    N.º ${p.id}', 50, 28,
          color: Colors.white70);
      texto(
          pago == null ? 'Cronograma semanal' : 'Recibo de pago #${pago['id']}',
          50,
          72,
          tam: 42,
          color: Colors.white);
      texto(p.nombre, 50, 140, color: Colors.white);
      texto(
          'Total  ${dinero(p.total)}     •     Saldo actual  ${dinero(p.saldo)}',
          50,
          222);
      if (pago == null) {
        texto('N.º', 50, 285);
        texto('Vencimiento', 160, 285);
        texto('Cuota', 440, 285);
        texto('Abonado', 730, 285);
      }
      for (int k = 0; k < parte.length; k++) {
        final y = 340.0 + k * 56;
        if (k.isEven)
          canvas.drawRect(Rect.fromLTWH(30, y - 8, 940, 54),
              Paint()..color = const Color(0xffEAF2FF));
        for (int j = 0; j < parte[k].length; j++) {
          texto(
              parte[k][j].toString(),
              pago == null
                  ? [50.0, 160.0, 440.0, 730.0][j]
                  : j == 0
                      ? 50
                      : 300,
              y,
              tam: 24,
              ancho: pago == null ? 240 : 630);
        }
      }
      final pic = rec.endRecording();
      final img = await pic.toImage(1000, alto);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      archivos.add(XFile.fromData(data!.buffer.asUint8List(),
          mimeType: 'image/png', name: 'prestamo_${p.id}_$i.png'));
      pic.dispose();
      img.dispose();
    }
    return archivos;
  }

  static String nombrePng(Prestamo p, Datos? pago, int pagina) => pago == null
      ? 'prestamo_${p.id}_${pagina + 1}.png'
      : "recibo_${p.id}_${pago['id']}_${pagina + 1}.png";
  static Future<void> compartir(Prestamo p, [Datos? pago]) async {
    final archivos = await generar(p, pago);
    await Share.shareXFiles(archivos, fileNameOverrides: [
      for (var i = 0; i < archivos.length; i++) nombrePng(p, pago, i)
    ]);
  }
}
