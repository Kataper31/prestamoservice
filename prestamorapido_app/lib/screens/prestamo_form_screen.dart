import 'package:flutter/services.dart';
import '../services/recursos.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/prestamo_service.dart';
import '../models/prestamo.dart';

class Formulario extends StatefulWidget {
  final PrestamoService api;
  final String tipo;
  final Datos? original;
  final List<Datos> clientes;
  final int? cliente;
  final Prestamo? prestamo;
  const Formulario(this.api, this.tipo, this.clientes,
      {super.key, this.original, this.cliente, this.prestamo});
  @override
  State<Formulario> createState() => _FormularioState();
}

class _FormularioState extends State<Formulario> {
  final clave = GlobalKey<FormState>();
  late final Datos d;
  bool cargando = false, conforme = false;
  String error = '';
  bool get cliente => widget.tipo == 'Cliente';
  bool get pago => widget.tipo == 'Pago';
  @override
  void initState() {
    super.initState();
    d = {
      'inicio': dia(DateTime.now()),
      'fecha': dia(DateTime.now()),
      'clienteId': widget.cliente,
      'semanas': 4,
      'interes': centimos(ajustes['tasa'] ?? '5') ?? 500,
      'dias': 7,
      'medio': 'Efectivo',
      'firma': '',
      'metodo': 'Efectivo',
      ...?widget.original
    };
  }

  bool ubicando = false;
  int revisionDireccion = 0;
  Future<void> localizar() async {
    FocusScope.of(context).unfocus();
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                scrollable: true,
                title: const Text('Usar mi ubicación'),
                content: const Text(
                    'Usa esta opción solo si estás en la dirección del cliente y tienes su autorización. Android puede consultar un servicio externo para convertir tu ubicación en una dirección aproximada. Revisa el resultado antes de guardarlo.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Consultar ubicación'))
                ]));
    if (ok != true || !mounted) return;
    setState(() => ubicando = true);
    try {
      final r = await const MethodChannel('rapido/ubicacion')
          .invokeMapMethod<String, dynamic>('direccion');
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final texto = r!['texto'] as String;
      final metros = (r['metros'] as num).ceil();
      final usar = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                  scrollable: true,
                  title: const Text('Revisa la dirección'),
                  content: Text(
                      '$texto\n\nPrecisión estimada del teléfono: $metros m. Comprueba calle y número. Puedes corregir el texto antes de guardar.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancelar')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Usar dirección'))
                  ]));
      if (mounted && usar == true)
        setState(() {
          d['direccion'] = texto;
          revisionDireccion++;
        });
    } on PlatformException catch (e) {
      if (mounted)
        aviso(context, e.message ?? 'Escribe la dirección manualmente.');
    } catch (_) {
      if (mounted)
        aviso(context,
            'No se pudo consultar la dirección. Puedes escribirla manualmente.');
    } finally {
      if (mounted) setState(() => ubicando = false);
    }
  }

  Widget campo(String key, String label,
      {bool importe = false, bool obligatorio = false}) {
    final valor = d[key];
    return TextFormField(
        initialValue: valor == null
            ? ''
            : importe
                ? (valor / 100).toStringAsFixed(2)
                : valor.toString(),
        decoration: InputDecoration(labelText: label),
        keyboardType: importe
            ? const TextInputType.numberWithOptions(decimal: true)
            : ['dni', 'semanas', 'telefono'].contains(key)
                ? TextInputType.number
                : TextInputType.text,
        onChanged: (s) => setState(() => d[key] = importe
            ? centimos(s)
            : key == 'semanas'
                ? int.tryParse(s)
                : s.trim()),
        validator: (s) {
          if (obligatorio && (s ?? '').trim().isEmpty)
            return 'Campo obligatorio';
          if (key == 'dni' && s!.isNotEmpty && !RegExp(r'^\d{8}$').hasMatch(s))
            return 'Ingresa 8 dígitos';
          if (importe &&
              (d[key] == null || d[key] < (key == 'interes' ? 0 : 1)))
            return 'Usa hasta dos decimales';
          if (key == 'semanas' &&
              (d[key] == null || d[key] < 1 || d[key] > 520))
            return 'Entre 1 y 520 cuotas';
          return null;
        });
  }

  Widget foto(String key, String label) {
    final String valor = d[key] ?? '';
    return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: valor.isEmpty
            ? const Icon(Icons.add_a_photo_outlined)
            : Image.memory(base64Decode(valor), width: 55, fit: BoxFit.cover),
        title: Text(label),
        subtitle: Text(valor.isEmpty ? 'Elegir imagen' : 'Cambiar imagen'),
        trailing: valor.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => d[key] = '')),
        onTap: () async {
          final origen = await showModalBottomSheet<ImageSource>(
              context: context,
              builder: (c) => SafeArea(
                      child: Wrap(spacing: 8, runSpacing: 6, children: [
                    for (final o in ImageSource.values)
                      ListTile(
                          title: Text(
                              o == ImageSource.camera ? 'Cámara' : 'Galería'),
                          onTap: () => Navigator.pop(c, o))
                  ])));
          if (origen == null) return;
          try {
            final archivo = await ImagePicker().pickImage(
                source: origen,
                maxWidth: 1300,
                maxHeight: 1300,
                imageQuality: 78);
            if (archivo == null) return;
            final bytes = await archivo.readAsBytes();
            if (bytes.length > 1500000)
              throw Exception('Máximo 1,5 MB por foto');
            if (mounted)
              setState(() {
                d[key] = base64Encode(bytes);
                error = '';
              });
          } catch (e) {
            if (mounted) setState(() => error = e.toString());
          }
        });
  }

  Future<void> guardar() async {
    if (cargando || !clave.currentState!.validate()) return;
    setState(() {
      cargando = true;
      error = '';
    });
    if (cliente && !conforme) {
      setState(() {
        cargando = false;
        error = 'Confirma la información al cliente';
      });
      return;
    }
    final id = widget.original?['id'];
    final ruta = cliente
        ? 'clientes'
        : pago
            ? 'prestamos/${widget.prestamo!.id}/pagos'
            : 'prestamos';
    final keys = cliente
        ? 'nombre dni telefono direccion observaciones foto portada documento'
        : pago
            ? 'monto metodo fecha nota comprobante'
            : 'clienteId capital interes inicio semanas dias medio firma';
    try {
      await widget.api.ejecutar(id == null ? ruta : '$ruta/$id',
          metodo: id == null ? 'POST' : 'PUT',
          datos: {
            if (cliente) 'informado': true,
            for (final k in keys.split(' ')) k: d[k] ?? ''
          });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted)
        setState(() {
          error = e.toString();
          cargando = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final key = pago ? 'fecha' : 'inicio';
    final total = (d['capital'] ?? 0) +
        (((d['capital'] ?? 0) * (d['interes'] ?? 0) + 5000) ~/ 10000);
    return Scaffold(
        appBar: AppBar(
            title: Text(widget.original == null
                ? 'Registro de ${widget.tipo.toLowerCase()}'
                : 'Editar ${widget.tipo.toLowerCase()}')),
        body: Form(
            key: clave,
            child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (cliente) ...[
                    campo('nombre', 'Nombre completo', obligatorio: true),
                    campo('dni', 'DNI · 8 dígitos', obligatorio: true),
                    campo('telefono', 'Teléfono'),
                    TextFormField(
                        key: ValueKey(revisionDireccion),
                        initialValue: d['direccion'] ?? '',
                        enabled: !ubicando,
                        maxLines: 3,
                        minLines: 1,
                        decoration:
                            const InputDecoration(labelText: 'Dirección'),
                        onChanged: (v) => d['direccion'] = v.trim(),
                        validator: (v) => (v?.length ?? 0) > 200
                            ? 'Reduce la dirección a 200 caracteres'
                            : null),
                    OutlinedButton.icon(
                        onPressed: ubicando || cargando ? null : localizar,
                        icon: const Icon(Icons.my_location),
                        label: Text(ubicando
                            ? 'Buscando dirección…'
                            : 'Usar mi ubicación')),
                    campo('observaciones', 'Observaciones'),
                    foto('foto', 'Perfil'),
                    foto('portada', 'Portada'),
                    foto('documento', 'DNI'),
                    CheckboxListTile(
                        value: conforme,
                        onChanged: (v) => setState(() => conforme = v!),
                        title: const Text(
                            'He informado al cliente sobre finalidad y privacidad y cuento con autorización cuando corresponde. Solo datos ficticios.'))
                  ] else ...[
                    if (pago) ...[
                      Text(
                          'Saldo pendiente   ${dinero(widget.prestamo!.saldo)}',
                          style: Theme.of(context).textTheme.titleLarge),
                      campo('monto', 'Abono en soles',
                          importe: true, obligatorio: true),
                      campo('metodo', 'Método de pago', obligatorio: true),
                      campo('nota', 'Nota'),
                      foto('comprobante', 'Comprobante')
                    ] else ...[
                      DropdownButtonFormField<int>(
                          initialValue: d['clienteId'],
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Cliente'),
                          items: [
                            for (final c in widget.clientes)
                              DropdownMenuItem<int>(
                                  value: c['id'],
                                  child: Text(c['nombre'],
                                      overflow: TextOverflow.ellipsis))
                          ],
                          onChanged: (v) => d['clienteId'] = v,
                          validator: (v) =>
                              v == null ? 'Elige un cliente' : null),
                      campo('capital', 'Capital en soles',
                          importe: true, obligatorio: true),
                      campo('interes', 'Interés total (%)',
                          importe: true, obligatorio: true),
                      Text('Total a cobrar   ${dinero(total)}',
                          style: Theme.of(context).textTheme.titleLarge),
                      campo('semanas', 'Número de cuotas', obligatorio: true),
                      DropdownButtonFormField<int>(
                          initialValue: d['dias'],
                          decoration:
                              const InputDecoration(labelText: 'Frecuencia'),
                          items: [
                            for (final e in {
                              1: 'Diaria',
                              7: 'Semanal',
                              15: 'Quincenal',
                              0: 'Mensual',
                              30: 'Cada 30 días',
                              ...(![0, 1, 7, 15, 30].contains(d['dias'])
                                  ? {d['dias'] as int: 'Cada ${d['dias']} días'}
                                  : <int, String>{})
                            }.entries)
                              DropdownMenuItem(
                                  value: e.key, child: Text(e.value))
                          ],
                          onChanged: (v) => setState(() => d['dias'] = v)),
                      boton('Personalizar intervalo', Icons.date_range,
                          () async {
                        final valor = int.tryParse(
                            await preguntar(context, 'Intervalo en días') ??
                                '');
                        if (valor != null && valor > 0 && valor <= 365)
                          setState(() => d['dias'] = valor);
                      }),
                      campo('medio', 'Método de desembolso'),
                      boton(
                          (d['firma'] ?? '') == ''
                              ? 'Capturar firma'
                              : 'Firma capturada',
                          Icons.draw, () async {
                        final s = await firma(context);
                        if (mounted && s != null)
                          setState(() => d['firma'] = s);
                      }),
                      if ((d['firma'] ?? '') != '')
                        Container(
                            color: Colors.white,
                            child: Image.memory(base64Decode(d['firma']),
                                height: 92, semanticLabel: 'Firma manuscrita'))
                    ],
                    ListTile(
                        leading: const Icon(Icons.calendar_month),
                        title: Text(pago ? 'Fecha de pago' : 'Fecha de inicio'),
                        subtitle: Text(fecha(d[key])),
                        onTap: () async {
                          final date = await showDatePicker(
                              context: context,
                              initialDate: DateTime.parse(d[key]),
                              firstDate: DateTime(1900),
                              lastDate: DateTime(2200));
                          if (date != null && mounted)
                            setState(() => d[key] = dia(date));
                        })
                  ],
                  if (error.isNotEmpty)
                    Text(error,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  FilledButton.icon(
                      onPressed: cargando || ubicando ? null : guardar,
                      icon: const Icon(Icons.check),
                      label: Text(cargando ? 'Guardando…' : 'Guardar'))
                ]
                    .map((w) => Padding(
                        padding: const EdgeInsets.only(bottom: 15), child: w))
                    .toList())));
  }
}
