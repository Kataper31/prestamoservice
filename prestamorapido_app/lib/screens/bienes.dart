import 'prestamo_form_screen.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/prestamo.dart';
import '../services/recursos.dart';
import '../services/prestamo_service.dart';

const referencias = {
  'Celular': 600,
  'Laptop': 1200,
  'Tablet': 500,
  'Computadora': 1100,
  'Televisor': 750,
  'Consola': 900,
  'Joya': 450,
  'Electrodoméstico': 350,
  'Herramienta': 250,
  'Bicicleta': 400,
  'Otro': 200
};
const especificas = {
  'Celular':
      '¿Qué RAM y almacenamiento tiene?|¿Funcionan el táctil, las cámaras y la batería?|¿Tiene bloqueos de cuenta?',
  'Laptop':
      '¿Qué procesador y RAM tiene?|¿Qué disco utiliza?|¿Cuánto dura la batería?',
  'Tablet': '¿Qué capacidad tiene?|¿Funciona el táctil?',
  'Computadora':
      '¿Qué procesador y tarjeta gráfica tiene?|¿Cuánta RAM y disco tiene?',
  'Televisor':
      '¿Cuántas pulgadas y qué resolución tiene?|¿Hay líneas o manchas en pantalla?',
  'Consola': '¿Qué versión y capacidad tiene?|¿Cuántos controles funcionan?',
  'Joya': '¿Qué material y peso declara?|¿Tiene certificado de autenticidad?',
  'Electrodoméstico':
      '¿Cuál es la capacidad y potencia?|¿Funciona sin ruidos o fugas?',
  'Herramienta': '¿Qué potencia tiene?|¿Incluye batería y accesorios?',
  'Bicicleta': '¿Qué tamaño de aro tiene?|¿Funcionan frenos y cambios?'
};
String preguntas(String categoria) {
  final lista = [
    '¿Qué marca y modelo es?',
    '¿Cuántos meses de uso tiene?',
    ...(especificas[categoria] ?? '¿Qué características tiene?').split('|'),
    '¿Qué daños o reparaciones presenta?',
    '¿Qué accesorios incluye?',
    '¿Cómo acredita su propiedad?',
    '¿Cuánto desea recibir?'
  ];
  return 'Hola, para evaluar tu objeto responde por número. La oferta requiere revisión presencial.\n${[
    for (int i = 0; i < lista.length; i++) "${i + 1}. ${lista[i]}"
  ].join('\n')}';
}

int valorar(int base, int descuento) => base * (100 - descuento) ~/ 100;
String descripcion(Datos b) => """${b['tipo']} · ${b['objeto']}
Cliente: ${b['nombre']}    Fecha: ${b['fecha']}
Valor de referencia: ${dinero(b['valor'])}
Importe acordado: ${dinero(b['oferta'])}
Estado: ${b['estado']}
${b['excedente'] > 0 ? 'Excedente a favor del cliente: ${dinero(b['excedente'])}' : ''}
${b['acuerdo'] ?? ''}
${b['entrega'] ?? ''}""";

class Inventario extends StatefulWidget {
  final PrestamoService api;
  final List<Datos> clientes;
  final List<Prestamo> prestamos;
  final Prestamo? credito;
  const Inventario(this.api, this.clientes, this.prestamos,
      {this.credito, super.key});
  @override
  State<Inventario> createState() => _InventarioState();
}

class _InventarioState extends State<Inventario> {
  List items = [];
  String buscar = '';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      cargar();
    });
  }

  Future<void> cargar() => proteger(context, () async {
        final List todos = await widget.api.ejecutar('bienes');
        items = todos
            .where((b) =>
                widget.credito == null || b['prestamoId'] == widget.credito!.id)
            .toList();
        if (mounted) setState(() {});
      });
  Future<void> nuevo([Datos? original]) async {
    if (widget.clientes.isEmpty) {
      aviso(context, 'Registra un cliente primero');
      return;
    }
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => Tasacion(widget.api, widget.clientes,
                widget.prestamos, widget.credito, original)));
    if (mounted) await cargar();
  }

  Future<void> abrir(Datos item) => proteger(context, () async {
        final ruta = "bienes/${item['id']}";
        final Datos b = await widget.api.ejecutar(ruta);
        if (mounted)
          setState(() => items = [
                for (final x in items)
                  if (x['id'] == b['id']) b else x
              ]);
        final fotos = (jsonDecode(b['fotos']) as List).cast<String>();
        if (!mounted) return;
        await showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (c) => SafeArea(
                child: FractionallySizedBox(
                    heightFactor: .85,
                    child:
                        ListView(padding: const EdgeInsets.all(20), children: [
                      encabezado(b['objeto'], b['estado']),
                      Wrap(spacing: 8, runSpacing: 6, children: [
                        for (final x in fotos)
                          Image.memory(base64Decode(x),
                              width: 100, height: 100, fit: BoxFit.cover)
                      ]),
                      SelectableText(descripcion(b)),
                      Text(
                          "Serie: ${b['serie'] ?? ''} · Ubicación: ${b['ubicacion'] ?? ''}\n${b['respuestas'] ?? ''}"),
                      boton(
                          'Compartir propuesta o constancia PDF',
                          Icons.picture_as_pdf,
                          () => proteger(
                              context,
                              () => documento("GAR-${b['id']}", descripcion(b),
                                  rubrica: b['firma'], fotos: fotos))),
                      boton('Mensaje', Icons.chat,
                          () => mensaje(c, descripcion(b))),
                      if (b['tipo'] == 'TASACION' && b['cerrado'] == null)
                        boton('Usar datos en nuevo acuerdo', Icons.edit_note,
                            () {
                          Navigator.pop(c);
                          nuevo(b);
                        }),
                      if (b['cerrado'] == null &&
                          (b['tipo'] != 'DACION' || b['excedente'] > 0))
                        FilledButton(
                            onPressed: () async {
                              final actualizado = await showDialog<Datos>(
                                  context: c,
                                  barrierDismissible: false,
                                  builder: (_) => _CierreBien(widget.api, b));
                              if (actualizado == null || !mounted) return;
                              setState(() => items = [
                                    for (final x in items)
                                      if (x['id'] == b['id']) actualizado else x
                                  ]);
                              if (c.mounted) Navigator.pop(c);
                              aviso(context,
                                  "Objeto #${b['id']} · ${actualizado['estado']}");
                              await cargar();
                            },
                            child: Text(b['tipo'] == 'TASACION'
                                ? 'Archivar propuesta'
                                : b['tipo'] == 'DACION'
                                    ? 'Confirmar devolución de excedente'
                                    : 'Registrar devolución del bien'))
                    ]))));
      });
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Empeños y garantías')),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => nuevo(),
          icon: const Icon(Icons.add),
          label: const Text('Evaluar objeto')),
      body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
          children: [
            encabezado('Inventario',
                '${items.where((b) => b['estado'] == 'En custodia').length} en custodia · ${items.length} registros'),
            TextField(
                decoration: const InputDecoration(
                    labelText: 'Objeto, cliente o código',
                    prefixIcon: Icon(Icons.search)),
                onChanged: (s) => setState(() => buscar = s.toLowerCase())),
            for (final b in items)
              if ((widget.credito == null ||
                      b['prestamoId'] == widget.credito!.id) &&
                  "${b['nombre']} ${b['objeto']} ${b['id']}"
                      .toLowerCase()
                      .contains(buscar))
                Card(
                    child: ListTile(
                        onTap: () => abrir(b),
                        leading: const Icon(Icons.inventory_2_outlined),
                        title: Text("#${b['id']} · ${b['objeto']}"),
                        subtitle: Text("${b['nombre']}\n${b['estado']}"),
                        trailing: Text(dinero(b['oferta'])))),
            if (items.isEmpty)
              const ListTile(
                  title: Text('Agrega una tasación o registra un acuerdo.'))
          ]));
}

class Tasacion extends StatefulWidget {
  final PrestamoService api;
  final List<Datos> clientes;
  final List<Prestamo> prestamos;
  final Prestamo? credito;
  final Datos? original;
  const Tasacion(
      this.api, this.clientes, this.prestamos, this.credito, this.original,
      {super.key});
  @override
  State<Tasacion> createState() => _TasacionState();
}

class _TasacionState extends State<Tasacion> {
  final Datos d = {
    'plazo': '30',
    'interes': '5',
    'objeto': '',
    'respuestas': '',
    'acuerdo': ''
  };
  final fotos = <String>[];
  final descuentos = {
    'Desgaste': 10,
    'Daños visibles': 20,
    'Falla funcional': 25,
    'Sin accesorios': 5
  };
  final marcas = <String>{};
  Datos precios = {...referencias};
  String tipo = 'TASACION', cat = 'Celular', analisis = '';
  int? cid, pid;
  bool ok = false, ocupado = false;
  int revision = 0;
  @override
  void initState() {
    super.initState();
    cid = widget.credito?.datos['clienteId'];
    pid = widget.credito?.id;
    if (pid != null) tipo = 'GARANTIA';
    final b = widget.original;
    if (b != null) {
      cid = b['clienteId'];
      cat = b['categoria'];
      for (final k in ['objeto', 'respuestas', 'serie', 'ubicacion']) {
        d[k] = b[k] ?? '';
      }
      fotos.addAll((jsonDecode(b['fotos']) as List).cast<String>());
    }
    widget.api.ejecutar('catalogo').then((v) {
      if (mounted) setState(() => precios.addAll(v));
    }).catchError((_) {});
  }

  Prestamo? get credito =>
      widget.prestamos.where((p) => p.id == pid).firstOrNull;
  int get valor =>
      centimos(d['valor'] ?? '') ??
      valorar((precios[cat] as int) * 100,
          marcas.fold<int>(0, (s, x) => s + descuentos[x]!));
  int get oferta =>
      centimos(d['oferta'] ?? '') ??
      (tipo == 'DACION' || tipo == 'GARANTIA' ? valor : valor * 70 ~/ 100);
  Future<void> guardar() async {
    if (ocupado) return;
    setState(() => ocupado = true);
    await proteger(context, () async {
      if (cid == null || d['objeto'].isEmpty)
        throw Exception('Selecciona cliente e identifica el objeto');
      if (tipo != 'TASACION' && (!ok || d['acuerdo'].isEmpty))
        throw Exception('Registra el acuerdo y confirma la recepción');
      for (final k in ['valor', 'oferta']) {
        if ((d[k] ?? '') != '' && centimos(d[k]) == null)
          throw Exception('Importe no válido');
      }
      if (tipo == 'DACION' &&
          oferta > (credito?.saldo ?? 0) &&
          !d['acuerdo'].toString().toLowerCase().contains('excedente'))
        throw Exception('Explica en el acuerdo cómo se devolverá el excedente');
      final tasa = centimos(d['interes']);
      final plazo = int.tryParse(d['plazo']);
      if (tipo == 'EMPENO' && (tasa == null || plazo == null))
        throw Exception('Revisa interés y plazo');
      await widget.api.ejecutar('bienes', metodo: 'POST', datos: {
        ...d,
        'tipo': tipo,
        'clienteId': cid,
        'prestamoId': pid,
        'saldoEsperado': credito?.saldo,
        'fotos': fotos,
        'categoria': cat,
        'interes': tipo == 'EMPENO' ? tasa : 0,
        'plazo': tipo == 'EMPENO' ? plazo : 1,
        'confirmado': ok,
        'valor': valor,
        'oferta': oferta,
        'acuerdo': tipo == 'TASACION'
            ? 'Oferta preliminar sujeta a revisión presencial'
            : "${d['acuerdo']}\n${tipo == 'EMPENO' ? 'Plazo $plazo días. Interés total ${d['interes']}%. Recuperación ${dinero(oferta + (oferta * tasa! + 5000) ~/ 10000)}' : tipo == 'GARANTIA' ? 'Respaldo sin nuevo préstamo ni abono.' : 'Entrega definitiva como parte de pago.'}"
      });
      if (mounted) Navigator.pop(context);
    });
    if (mounted) setState(() => ocupado = false);
  }

  @override
  Widget build(BuildContext context) {
    final previo = ['GARANTIA', 'DACION'].contains(tipo);
    return Scaffold(
        appBar: AppBar(title: const Text('Evaluar objeto')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          encabezado('Tasación simulada',
              'Catálogo de demostración. Las fotos son evidencia; el sistema no reconoce imágenes reales.'),
          DropdownButtonFormField<int>(
              initialValue: cid,
              decoration: const InputDecoration(labelText: 'Cliente'),
              items: [
                for (final c in widget.clientes)
                  DropdownMenuItem<int>(
                      value: c['id'], child: Text(c['nombre']))
              ],
              onChanged: (v) => setState(() {
                    cid = v;
                    pid = null;
                  })),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
              initialValue: tipo,
              items: [
                for (final t in {
                  'TASACION': 'Propuesta preliminar',
                  'EMPENO': 'Empeño directo',
                  'GARANTIA': 'Garantía de deuda',
                  'DACION': 'Objeto como parte de pago'
                }.entries)
                  DropdownMenuItem(value: t.key, child: Text(t.value))
              ],
              onChanged: (v) => setState(() {
                    tipo = v!;
                    ok = false;
                  })),
          if (previo)
            DropdownButtonFormField<int>(
                key: ValueKey(cid),
                initialValue: credito?.saldo == 0 ? null : pid,
                decoration: const InputDecoration(labelText: 'Deuda pendiente'),
                items: [
                  for (final p in widget.prestamos)
                    if (p.saldo > 0 && p.datos['clienteId'] == cid)
                      DropdownMenuItem(
                          value: p.id,
                          child: Text('#${p.id} · ${dinero(p.saldo)}'))
                ],
                onChanged: (v) => setState(() => pid = v)),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final f in fotos)
              GestureDetector(
                  onTap: () => setState(() => fotos.remove(f)),
                  child: Image.memory(base64Decode(f),
                      height: 80, width: 80, fit: BoxFit.cover))
          ]),
          if (fotos.length < 4)
            boton(
                'Foto · toca una para retirar',
                Icons.camera_alt,
                () => proteger(context, () async {
                      final v = await imagen(context);
                      if (v != null) setState(() => fotos.add(v));
                    })),
          DropdownButtonFormField<String>(
              initialValue: cat,
              items: [
                for (final k in referencias.keys)
                  DropdownMenuItem(value: k, child: Text(k))
              ],
              onChanged: (v) => setState(() {
                    cat = v!;
                    analisis = '';
                  })),
          boton('Simular reconocimiento', Icons.auto_awesome, () async {
            setState(() => analisis = 'Preparando ejemplo…');
            await Future.delayed(const Duration(milliseconds: 650));
            if (mounted)
              setState(() {
                analisis = 'Ejemplo sugerido · confirma o corrige el modelo';
                d['objeto'] = {
                      'Celular': 'Samsung Galaxy A54',
                      'Laptop': 'Lenovo IdeaPad',
                      'Consola': 'PlayStation 4'
                    }[cat] ??
                    cat;
                revision++;
              });
          }),
          Text(analisis),
          KeyedSubtree(
              key: ValueKey(revision),
              child: entrada('Marca y modelo', d, 'objeto')),
          boton('Preguntas para WhatsApp', Icons.chat,
              () => mensaje(context, preguntas(cat))),
          entrada('Pegar respuestas numeradas', d, 'respuestas',
              lineas: 4, cambio: () => setState(() {})),
          for (final r in RegExp(r'^(\d+)[.)-]\s*(.+)$', multiLine: true)
              .allMatches(d['respuestas']))
            if ((int.tryParse(r[1]!) ?? 999) <
                preguntas(cat).split('\n').length)
              ListTile(
                  title: Text(preguntas(cat).split('\n')[int.parse(r[1]!)]),
                  subtitle: Text(r[2]!)),
          Text('Referencia simulada · S/ ${precios[cat]}'),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final x in descuentos.entries)
              FilterChip(
                  label: Text('${x.key} −${x.value}%'),
                  selected: marcas.contains(x.key),
                  onSelected: (v) => setState(() {
                        if (v) {
                          marcas.add(x.key);
                        } else {
                          marcas.remove(x.key);
                        }
                      }))
          ]),
          entrada('Valor revisado en soles (opcional)', d, 'valor',
              numero: true, cambio: () => setState(() {})),
          entrada('Importe negociado (opcional)', d, 'oferta',
              numero: true, cambio: () => setState(() {})),
          encabezado(
              dinero(oferta),
              'Valor ${dinero(valor)} · ${tipo == 'GARANTIA' ? 'Sin cambios al saldo' : tipo == 'DACION' ? 'Excedente ${dinero((oferta - (credito?.saldo ?? 0)).clamp(0, oferta))}' : 'Sugerencia al 70% · ${dinero(valor * 70 ~/ 100)}'}'),
          if (tipo == 'EMPENO') ...[
            entrada('Plazo en días', d, 'plazo', numero: true),
            entrada('Interés total (%)', d, 'interes',
                numero: true, cambio: () => setState(() {})),
            Text(
                'Recuperación: ${dinero(oferta + (oferta * (centimos(d['interes']) ?? 0) + 5000) ~/ 10000)}')
          ],
          if (tipo != 'TASACION') ...[
            entrada('Serie o identificación', d, 'serie'),
            entrada('Lugar de custodia', d, 'ubicacion'),
            entrada('Acuerdo, estado físico y condiciones', d, 'acuerdo',
                lineas: 4),
            boton(d['firma'] == null ? 'Registrar firma' : 'Firma capturada',
                Icons.draw, () async {
              final s = await firma(context);
              if (s != null) setState(() => d['firma'] = s);
            }),
            CheckboxListTile(
                value: ok,
                onChanged: (v) => setState(() => ok = v!),
                title: const Text(
                    'Confirmo revisión, procedencia, entrega del objeto y acuerdo de ambas partes.'))
          ],
          FilledButton(
              onPressed: ocupado ? null : guardar,
              child: Text(ocupado ? 'Guardando…' : 'Registrar operación'))
        ]));
  }
}

class _CierreBien extends StatefulWidget {
  final PrestamoService api;
  final Datos bien;
  const _CierreBien(this.api, this.bien);
  @override
  State<_CierreBien> createState() => _CierreBienState();
}

class _CierreBienState extends State<_CierreBien> {
  Datos get b => widget.bien;
  bool get devolucion => b['tipo'] == 'EMPENO' || b['tipo'] == 'GARANTIA';
  bool ocupado = false;
  Prestamo? vinculado;
  int? get saldo => vinculado?.saldo;
  String resultado = '';
  int consultas = 0;
  Future<void> registrarPago() async {
    final p = vinculado;
    if (ocupado || p == null || p.saldo <= 0) return;
    final guardado = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => Formulario(widget.api, 'Pago', const [], prestamo: p)));
    if (mounted && guardado == true) await consultar();
  }

  String nota = '', error = '';
  @override
  void initState() {
    super.initState();
    if (devolucion) consultar();
  }

  Future<void> consultar() async {
    final anterior = saldo;
    resultado = "";
    setState(() {
      ocupado = true;
      error = '';
    });
    try {
      final p = await widget.api.ejecutar("prestamos/${b['prestamoId']}");
      final actualizado = Prestamo(p);
      if (actualizado.id != b['prestamoId'])
        throw StateError('Préstamo incorrecto');
      final monto = actualizado.saldo;
      vinculado = actualizado;
      consultas++;
      resultado = monto == 0
          ? 'Saldo cancelado. Confirma la entrega solo después de devolver el objeto.'
          : 'Consulta $consultas · ${anterior == monto ? "Saldo sin cambios" : "Saldo verificado"}. Consultar no registra pagos.';
    } catch (_) {
      vinculado = null;
      error = 'No se pudo consultar el préstamo. Revisa la conexión.';
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Future<void> confirmar() async {
    if (ocupado) return;
    if (nota.trim().isEmpty) {
      setState(() => error = 'Escribe la constancia para continuar.');
      return;
    }
    setState(() {
      ocupado = true;
      error = '';
    });
    try {
      final Datos respuesta = await widget.api.ejecutar(
          "bienes/${b['id']}/cerrar",
          metodo: 'PUT',
          datos: {'evidencia': nota.trim()});
      if (respuesta['id'] != b['id'] ||
          respuesta['cerrado'] == null ||
          (devolucion && respuesta['estado'] != 'Devuelto'))
        throw Exception('Cierre sin confirmar');
      if (mounted) Navigator.pop(context, respuesta);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        ocupado = false;
        error = e is Exception && e.toString().contains('saldo pendiente')
            ? 'Aún hay saldo pendiente. Revisa el préstamo.'
            : 'No se confirmó el cierre. Vuelve a abrir la ficha para comprobar el estado antes de reintentar.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !ocupado,
      child: AlertDialog(
          scrollable: true,
          title: Text(devolucion ? 'Devolver objeto' : 'Constancia de cierre'),
          content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("#${b['id']} · ${b['objeto']}\n${b['nombre']}"),
                if (devolucion) ...[
                  const SizedBox(height: 12),
                  Text("Préstamo #${b['prestamoId']}"),
                  if (saldo != null) Text('Saldo pendiente: ${dinero(saldo!)}'),
                  if (resultado.isNotEmpty)
                    Semantics(
                        liveRegion: true,
                        child: Text(resultado,
                            style: Theme.of(context).textTheme.titleSmall)),
                  if ((saldo ?? 0) > 0)
                    const Text(
                        'El objeto sigue en custodia hasta que el saldo sea cero. Registra solo pagos recibidos que aún no figuren en el préstamo.'),
                ],
                if (!devolucion || saldo == 0)
                  TextField(
                      maxLines: 3,
                      maxLength: 1999,
                      enabled: !ocupado,
                      decoration: InputDecoration(
                          labelText: devolucion
                              ? 'Constancia de entrega'
                              : 'Constancia de cierre'),
                      onChanged: (v) => nota = v),
                if (ocupado) const LinearProgressIndicator(),
                if (error.isNotEmpty)
                  Text(error,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error))
              ]),
          actions: [
            TextButton(
                onPressed: ocupado ? null : () => Navigator.pop(context),
                child: const Text('Cancelar')),
            if (devolucion && saldo != 0)
              TextButton(
                  onPressed: ocupado ? null : consultar,
                  child: const Text('Consultar saldo')),
            if (devolucion && (saldo ?? 0) > 0)
              FilledButton(
                  onPressed: ocupado ? null : registrarPago,
                  child: const Text('Registrar pago')),
            if (!devolucion || saldo == 0)
              FilledButton(
                  onPressed: ocupado ? null : confirmar,
                  child: const Text('Confirmar'))
          ]));
}
