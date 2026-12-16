import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:signature/signature.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/prestamo.dart';
import '../config/api_config.dart';

Datos cuenta = {}, ajustes = {};
String get negocio =>
    cuenta['negocio'] ?? cuenta['nombre'] ?? 'Préstamo Rápido';
void aviso(BuildContext c, Object error) {
  if (c.mounted)
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text('$error')));
}

Future<void> proteger(BuildContext c, Future<void> Function() f) async {
  try {
    await f();
  } catch (e) {
    aviso(c, e);
  }
}

Widget boton(String titulo, IconData icon, VoidCallback accion) =>
    OutlinedButton.icon(
        onPressed: accion, icon: Icon(icon, size: 19), label: Text(titulo));
Widget encabezado(String titulo, String subtitulo) => Container(
    padding: const EdgeInsets.all(20),
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
            colors: [Color(0xff102B50), Color(0xff195AC4)])),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(titulo,
          style: const TextStyle(
              color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(subtitulo, style: const TextStyle(color: Colors.white))
    ]));
Widget entrada(String label, Datos d, String key,
        {int lineas = 1, VoidCallback? cambio, bool numero = false}) =>
    Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: TextFormField(
            key: ValueKey(key),
            initialValue: d[key]?.toString(),
            decoration: InputDecoration(labelText: label),
            minLines: lineas,
            maxLines: lineas + 1,
            keyboardType: numero
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.multiline,
            onChanged: (s) {
              d[key] = s.trim();
              cambio?.call();
            }));
Future<String?> preguntar(BuildContext c, String titulo,
    {String? inicial}) async {
  String v = inicial ?? '';
  return showDialog<String>(
      context: c,
      builder: (ctx) => AlertDialog(
              title: Text(titulo),
              content: TextFormField(
                  initialValue: v, maxLines: 4, onChanged: (s) => v = s),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar')),
                FilledButton(
                    onPressed: () {
                      if (v.trim().isNotEmpty) Navigator.pop(ctx, v.trim());
                    },
                    child: const Text('Confirmar'))
              ]));
}

Future<String?> imagen(BuildContext c) async {
  final o = await showModalBottomSheet<ImageSource>(
      context: c,
      builder: (ctx) => SafeArea(
              child: Wrap(children: [
            for (final x in ImageSource.values)
              ListTile(
                  title: Text(
                      x == ImageSource.camera ? 'Cámara' : 'Elegir fotografía'),
                  onTap: () => Navigator.pop(ctx, x))
          ])));
  if (o == null) return null;
  final file = await ImagePicker()
      .pickImage(source: o, maxWidth: 1100, maxHeight: 1100, imageQuality: 76);
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  if (bytes.length > 1400000) throw Exception('Elige una imagen más pequeña');
  return base64Encode(bytes);
}

Future<String?> firma(BuildContext c) {
  FocusScope.of(c).unfocus();
  return Navigator.push<String>(
      c,
      MaterialPageRoute(
          fullscreenDialog: true, builder: (_) => const _Firma()));
}

class _Firma extends StatefulWidget {
  const _Firma();
  @override
  State<_Firma> createState() => _FirmaState();
}

class _FirmaState extends State<_Firma> {
  final pad = SignatureController(
      penStrokeWidth: 3, exportBackgroundColor: Colors.white);
  bool guardando = false;
  @override
  void dispose() {
    pad.dispose();
    super.dispose();
  }

  Future<void> guardar() async {
    if (pad.isEmpty) {
      aviso(context, 'Dibuja tu firma antes de guardar.');
      return;
    }
    setState(() => guardando = true);
    try {
      final bytes = await pad.toPngBytes();
      if (!mounted) return;
      if (bytes != null) {
        Navigator.pop(context, base64Encode(bytes));
        return;
      }
      aviso(context, 'Añade un trazo más largo.');
    } catch (_) {
      if (mounted)
        aviso(context, 'No se pudo guardar la firma. Inténtalo nuevamente.');
    } finally {
      if (mounted) setState(() => guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: const Text('Firma manuscrita')),
      body: SafeArea(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                const Text('Firma con el dedo dentro del recuadro blanco.'),
                const SizedBox(height: 12),
                Expanded(
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: IgnorePointer(
                            ignoring: guardando,
                            child: Signature(
                                controller: pad,
                                backgroundColor: Colors.white)))),
                const SizedBox(height: 12),
                Wrap(alignment: WrapAlignment.center, children: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancelar')),
                  TextButton(
                      onPressed: guardando ? null : pad.clear,
                      child: const Text('Limpiar')),
                  FilledButton(
                      onPressed: guardando ? null : guardar,
                      child: const Text('Guardar'))
                ])
              ]))));
}

Future<void> documento(String titulo, String contenido,
    {String? rubrica, List<String> fotos = const []}) async {
  final doc = pw.Document();
  final verde = PdfColor.fromHex('#102B50');
  pw.Widget foto(String s, double h) =>
      pw.Image(pw.MemoryImage(base64Decode(s)),
          height: h, width: 115, fit: pw.BoxFit.contain);
  doc.addPage(pw.MultiPage(
      maxPages: 70,
      header: (_) => pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 18),
          color: verde,
          padding: const pw.EdgeInsets.all(16),
          child: pw.Row(children: [
            if ((ajustes['logo'] ?? '') != '') foto(ajustes['logo'], 40),
            pw.Expanded(
                child: pw.Text('$negocio  /  $titulo',
                    style: pw.TextStyle(fontSize: 16, color: PdfColors.white)))
          ])),
      footer: (ctx) => pw.Text(
          'DEMOSTRACIÓN ACADÉMICA  |  Sin validez comercial  |  ${ctx.pageNumber} / ${ctx.pagesCount}'),
      build: (_) => [
            pw.Text(
                'Negocio #${cuenta['id']}    ${cuenta['telefono'] ?? ''}    ${fecha(dia(DateTime.now()))}'),
            pw.Divider(),
            for (final linea in contenido.split('\n'))
              pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 3),
                  child: pw.Text(linea)),
            if (fotos.isNotEmpty)
              pw.Wrap(children: [for (final v in fotos) foto(v, 100)]),
            pw.Divider(),
            pw.Text('Firmas registradas'),
            pw.Row(children: [
              if (rubrica != null && rubrica.isNotEmpty) foto(rubrica, 55),
              if ((ajustes['firma'] ?? '') != '') foto(ajustes['firma'], 55)
            ]),
            pw.Text('Canal reservado: ${ApiConfig.baseUrl}/denuncias')
          ]));
  await Share.shareXFiles([
    XFile.fromData(await doc.save(), mimeType: 'application/pdf')
  ], fileNameOverrides: [
    'Rapido_${DateTime.now().millisecondsSinceEpoch}.pdf'
  ]);
}

Future<void> mensaje(BuildContext c, String inicial, [String? tel]) async {
  String t = inicial;
  await showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                  20, 18, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextFormField(
                    initialValue: t,
                    minLines: 5,
                    maxLines: 12,
                    onChanged: (s) => t = s,
                    decoration: const InputDecoration(
                        labelText: 'Revisa antes de enviar')),
                Wrap(spacing: 8, children: [
                  boton('Copiar', Icons.copy, () {
                    Clipboard.setData(ClipboardData(text: t));
                    Navigator.pop(ctx);
                    aviso(c, 'Texto copiado');
                  }),
                  boton('WhatsApp', Icons.chat, () async {
                    var n = (tel ?? '').replaceAll(RegExp('[^0-9]'), '');
                    if (n.length == 9) n = '51$n';
                    if (!await launchUrl(Uri.https('wa.me', '/$n', {'text': t}),
                        mode: LaunchMode.externalApplication))
                      await Share.share(t);
                  }),
                  boton('Compartir', Icons.share, () => Share.share(t))
                ])
              ]))));
}

String contrato(Prestamo p) =>
    'Cliente: ${p.nombre}\nInicio: ${fecha(p.datos['inicio'])}    Medio: ${p.datos['medio'] ?? ''}\nCapital: ${dinero(p.datos['capital'])}    Interés pactado: ${p.datos['interes'] / 100}%\nTotal: ${dinero(p.total)}    Saldo: ${dinero(p.saldo)}\nCuota    Vencimiento    Importe    Abonado\n${p.cuotas.map((q) => "${q['numero']}     ${fecha(q['vence'])}      ${dinero(q['monto'])}      ${dinero(q['pagado'])}").join('\n')}\nSin cargos automáticos por atraso. Cambios sujetos a acuerdo documentado.';

Future<String?> clavePrivada(BuildContext c, String texto) async {
  String valor = '';
  return showDialog<String>(
      context: c,
      builder: (ctx) => AlertDialog(
              title: Text(texto),
              content:
                  TextField(obscureText: true, onChanged: (s) => valor = s),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Volver')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, valor),
                    child: const Text('Continuar'))
              ]));
}
