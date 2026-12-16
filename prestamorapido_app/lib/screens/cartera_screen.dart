import '../services/recursos.dart';
import 'planes.dart';
import 'agenda.dart';
import 'negocio.dart';
import 'bienes.dart';
import 'reporte_screen.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/prestamo.dart';
import '../services/auth_service.dart';
import '../services/prestamo_service.dart';
import '../services/imagen_service.dart';
import 'prestamo_form_screen.dart';

class CarteraScreen extends StatefulWidget {
  final AuthService authService;
  const CarteraScreen({super.key, required this.authService});
  @override
  State<CarteraScreen> createState() => _CarteraState();
}

class _CarteraState extends State<CarteraScreen> {
  late final api = PrestamoService(widget.authService);
  List<Datos> clientes = [];
  List<Prestamo> prestamos = [];
  int tab = 0;
  bool ocultar = false;
  String estado = 'Todos';
  Datos resumenApi = {};
  Future<void> abrir(Widget pantalla) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
    if (mounted) await cargar();
  }

  void inventario([Prestamo? p]) =>
      abrir(Inventario(api, clientes, prestamos, credito: p));
  void mensajes([Prestamo? p, Datos? c]) {
    c ??= clientes.where((x) => x['id'] == p?.datos['clienteId']).firstOrNull;
    final saludo = "Hola ${c?['nombre'] ?? ''}. Somos $negocio.";
    final textos = {
      'Presentación': ajustes['saludo'] ??
          '$saludo Ofrecemos préstamos y evaluación de objetos en garantía. ¿Qué servicio deseas consultar?',
      'Solicitud de fotografías':
          '$saludo Envíanos fotos de frente, reverso, laterales y daños visibles, sin documentos personales en la imagen.',
      'Alternativas de pago':
          '$saludo Podemos evaluar una ampliación sin recargo, una garantía o una entrega voluntaria en pago. Revisaremos las condiciones juntos antes de acordar cualquier cambio.',
      'Recuperar garantía':
          '$saludo Coordinemos la devolución de tu objeto. Confirma la fecha y hora que prefieres.',
      if (p != null)
        'Resumen de deuda':
            '$saludo Tu saldo registrado es ${dinero(p.saldo)}. Próximo vencimiento: ${p.saldo == 0 ? 'cancelado' : fecha(p.cuotas.firstWhere((x) => x['pagado'] < x['monto'])['vence'])}. ${ajustes['billetera'] ?? ''}',
      if (p?.saldo == 0)
        'Cancelación':
            '$saludo Confirmamos el pago total del préstamo #${p!.id}. Gracias.',
    };
    showModalBottomSheet(
        context: context,
        builder: (ctx) => SafeArea(
                child: ListView(shrinkWrap: true, children: [
              for (final e in textos.entries)
                ListTile(
                    leading: const Icon(Icons.chat_bubble_outline),
                    title: Text(e.key),
                    onTap: () {
                      Navigator.pop(ctx);
                      mensaje(context, e.value, c?['telefono']);
                    })
            ])));
  }

  Future<void> cancelar(Prestamo p) async {
    final medio = await preguntar(
        context, 'Registrar pago de ${dinero(p.saldo)} · Medio de pago',
        inicial: 'Efectivo');
    if (medio == null || !mounted) return;
    await proteger(context, () async {
      await api.ejecutar('prestamos/${p.id}/pagos', metodo: 'POST', datos: {
        'monto': p.saldo,
        'fecha': dia(DateTime.now()),
        'metodo': medio,
        'nota': 'Cancelación total',
        'comprobante': ''
      });
      if (mounted) await cargar();
    });
  }

  int? cid, pid;
  String filtro = '', error = '';
  bool ocupado = false;
  Datos? get cliente => clientes.where((c) => c['id'] == cid).firstOrNull;
  Prestamo? get prestamo => prestamos.where((p) => p.id == pid).firstOrNull;
  @override
  void initState() {
    super.initState();
    cargar();
  }

  Future<void> cargar() async {
    if (ocupado) return;
    setState(() {
      ocupado = true;
      error = '';
    });
    try {
      final c = await api.clientes();
      final p = await api.prestamos();
      resumenApi = await api.ejecutar('prestamos/resumen');
      if (mounted)
        setState(() {
          clientes = c;
          prestamos = p;
        });
    } catch (e) {
      error = 'No se pudo actualizar. $e';
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  void avisar(Object msg) {
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$msg')));
  }

  Future<void> formulario(String tipo, [Datos? original]) async {
    if (tipo == 'Préstamo' && clientes.isEmpty) {
      avisar('Primero registra un cliente');
      return;
    }
    final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            builder: (_) => Formulario(api, tipo, clientes,
                original: original, cliente: cid, prestamo: prestamo)));
    if (ok == true && mounted) await cargar();
  }

  Future<void> confirmar(String ruta, String titulo,
      {bool anular = false}) async {
    String motivo = '';
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: Text(titulo),
                content: anular
                    ? TextField(
                        decoration: const InputDecoration(labelText: 'Motivo'),
                        onChanged: (v) => motivo = v)
                    : const Text('Esta acción es permanente.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Cancelar')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Confirmar'))
                ]));
    if (ok != true || !mounted) return;
    try {
      await api.ejecutar(ruta,
          metodo: anular ? 'PUT' : 'DELETE',
          datos: anular ? {'motivo': motivo} : null);
      if (!mounted) return;
      if (!anular) atras();
      await cargar();
    } catch (e) {
      avisar(e);
    }
  }

  void atras() => setState(() {
        if (pid != null) {
          pid = null;
        } else {
          cid = null;
        }
      });
  void ver(String foto) {
    if (!mounted) return;
    showDialog(
        context: context,
        builder: (c) => Dialog(
            child: ColoredBox(
                color: Colors.white,
                child: InteractiveViewer(
                    child: Image.memory(base64Decode(foto))))));
  }

  Widget titulo(String s) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Text(s,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w700)));
  Widget resumen(String label, int saldo, String detalle) => Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
              colors: [Color(0xff102B50), Color(0xff195AC4)])),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child:
                  Text(label, style: const TextStyle(color: Colors.white70))),
          IconButton(
              color: Colors.white,
              tooltip: ocultar ? 'Mostrar importes' : 'Ocultar importes',
              icon: Icon(ocultar
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
              onPressed: () => setState(() => ocultar = !ocultar))
        ]),
        Text(ocultar ? '••••••' : dinero(saldo),
            style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Text(ocultar ? 'Importes ocultos' : detalle,
            style: const TextStyle(color: Colors.white))
      ]));
  Widget tarjeta(Prestamo p) => Card(
      child: ListTile(
          onTap: () => setState(() => pid = p.id),
          title: Text(p.nombre,
              style: TextStyle(
                  color: p.estado == 'Atrasado' ? Colors.red : null,
                  fontWeight: FontWeight.w600)),
          subtitle: Text(
              '#${p.id} · ${p.estado} · ${fecha(p.cuotas.last['vence'])}\n${ocultar ? '••••' : "${dinero(p.datos['capital'])} + ${p.datos['interes'] / 100}% = ${dinero(p.total)}"}'),
          trailing: Text(ocultar ? '••••' : dinero(p.saldo),
              style: const TextStyle(fontWeight: FontWeight.bold))));
  Widget avatar(Datos c) => CircleAvatar(
      backgroundImage:
          (c['foto'] ?? '') == '' ? null : MemoryImage(base64Decode(c['foto'])),
      child: (c['foto'] ?? '') == '' ? const Icon(Icons.person_outline) : null);
  List<Widget> ficha(Datos c) => [
        if (c['portada'] != '')
          ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.memory(base64Decode(c['portada']),
                  height: 160, fit: BoxFit.cover)),
        ListTile(
            leading: avatar(c),
            title: Text(c['nombre']),
            subtitle: Text([
              'DNI ••••${(c['dni'] as String).substring(4)}',
              c['telefono'],
              c['direccion'],
              c['observaciones']
            ].where((x) => x != null && x != '').join('\n'))),
        Wrap(spacing: 8, runSpacing: 6, children: [
          boton('Mensajes', Icons.chat, () => mensajes(null, c)),
          for (final k in ['foto', 'portada', 'documento'])
            if (c[k] != '')
              TextButton(
                  onPressed: () => ver(c[k]),
                  child: Text(k == 'documento' ? 'DNI' : k)),
          IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => formulario('Cliente', c)),
          IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => confirmar('clientes/$cid', '¿Eliminar cliente?'))
        ]),
        titulo('Préstamos'),
        for (final p in prestamos)
          if (p.datos['clienteId'] == cid) tarjeta(p)
      ];
  Future<void> compartir(Prestamo p, [Datos? pago]) async {
    try {
      await ImagenService.compartir(p, pago);
    } catch (_) {
      if (mounted)
        avisar(
            'No se pudo compartir el PNG. Revisa el almacenamiento y las aplicaciones disponibles.');
    }
  }

  List<Widget> detalle(Prestamo p) => [
        resumen(p.nombre, p.saldo,
            'Saldo pendiente   ·   ${p.estado}\nCapital ${dinero(p.datos['capital'])}   ·   Interés ${p.datos['interes'] / 100}%\nTotal ${dinero(p.total)}   ·   ${p.cuotas.length} cuotas'),
        Wrap(spacing: 8, runSpacing: 6, children: [
          TextButton.icon(
              onPressed: () => compartir(p),
              icon: const Icon(Icons.ios_share),
              label: const Text('Compartir PNG')),
          boton(
              'Cronograma PDF',
              Icons.picture_as_pdf,
              () => proteger(context,
                  () => documento('Cronograma #${p.id}', contrato(p)))),
          boton(
              p.saldo == 0 ? 'Constancia de cancelación' : 'Acuerdo PDF',
              Icons.draw,
              () => proteger(
                  context,
                  () => documento(
                      p.saldo == 0
                          ? 'Cancelación #${p.id}'
                          : 'Préstamo #${p.id}',
                      contrato(p),
                      rubrica: p.datos['firma']))),
          boton('Mensajes', Icons.chat, () => mensajes(p)),
          boton('Garantía o dación', Icons.inventory_2_outlined,
              () => inventario(p)),
          boton(
              'Acuerdos y mora', Icons.date_range, () => abrir(Planes(api, p))),
          if (p.saldo > 0)
            boton('Marcar como pagado', Icons.done_all, () => cancelar(p)),
          if (p.datos['bloqueado'] != true) ...[
            IconButton(
                onPressed: () => formulario('Préstamo', p.datos),
                icon: const Icon(Icons.edit_outlined)),
            IconButton(
                onPressed: () =>
                    confirmar('prestamos/$pid', '¿Eliminar préstamo?'),
                icon: const Icon(Icons.delete_outline))
          ]
        ]),
        if ((p.datos['firma'] ?? '') != '')
          Card(
              child: ListTile(
                  leading: const Icon(Icons.draw_outlined),
                  title: const Text('Ver firma manuscrita'),
                  onTap: () => ver(p.datos['firma']))),
        if (p.pagos.isNotEmpty) titulo('Historial de pagos'),
        for (final a in p.pagos)
          Card(
              child: ExpansionTile(
                  title: Text(ocultar
                      ? a['metodo']
                      : '${dinero(a['monto'])}  ·  ${a['metodo']}'),
                  subtitle: Text(
                      '${fecha(a['fecha'])}   ${a['motivo'] == null ? '' : 'Anulado'}'),
                  children: [
                Text(a['motivo'] ?? a['nota'] ?? ''),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  if (a['adjunto'])
                    TextButton(
                        onPressed: () async {
                          try {
                            ver((await api.ejecutar(
                                'prestamos/$pid/pagos/${a['id']}'))['imagen']);
                          } catch (e) {
                            avisar(e);
                          }
                        },
                        child: const Text('Ver comprobante')),
                  if (a['motivo'] == null) ...[
                    boton(
                        'Recibo PDF',
                        Icons.picture_as_pdf,
                        () => proteger(
                            context,
                            () => documento("Recibo #${a['id']}",
                                "${p.nombre}\nPréstamo #${p.id} · ${fecha(a['fecha'])}\nImporte: ${dinero(a['monto'])} · ${a['metodo']}\nSaldo actual: ${dinero(p.saldo)}\n${a['nota'] ?? ''}"))),
                    TextButton(
                        onPressed: () => compartir(p, a),
                        child: const Text('Enviar recibo')),
                    TextButton(
                        onPressed: () => confirmar(
                            'prestamos/$pid/pagos/${a['id']}/anular',
                            'Anular pago',
                            anular: true),
                        child: const Text('Anular'))
                  ]
                ])
              ])),
        titulo('Cronograma semanal'),
        for (final c in p.cuotas)
          ListTile(
              leading: CircleAvatar(child: Text('${c['numero']}')),
              title: Text(fecha(c['vence'])),
              subtitle: Text(
                  ocultar ? 'Abono ••••' : 'Abono  ${dinero(c['pagado'])}'),
              trailing: c['monto'] == c['pagado']
                  ? const Icon(Icons.check_circle, color: Colors.teal)
                  : Text(ocultar ? '••••' : dinero(c['monto'] - c['pagado']),
                      style: TextStyle(
                          color: (c['vence'] as String)
                                      .compareTo(dia(DateTime.now())) <
                                  0
                              ? Theme.of(context).colorScheme.error
                              : null)))
      ];
  List<Widget> inicio() {
    final hoy = dia(DateTime.now());
    final saldo = prestamos.fold<int>(0, (s, p) => s + p.saldo);
    final total = prestamos.fold<int>(0, (s, p) => s + p.total);
    final cobros = prestamos.where((p) => p.pendientes(hoy).isNotEmpty);
    final vencido = cobros
        .expand((p) => p.pendientes(hoy))
        .fold<int>(0, (s, c) => s + (c['monto'] as int) - (c['pagado'] as int));
    final pendientes = prestamos
        .expand((p) => p.cuotas)
        .where((c) => c['pagado'] < c['monto'])
        .toList();
    final proximos = [
      for (final p in prestamos)
        for (final c in p.cuotas)
          if (c['pagado'] < c['monto'] &&
              (c['vence'] as String).compareTo(hoy) > 0)
            (p, c)
    ]..sort((a, b) => (a.$2['vence'] as String).compareTo(b.$2['vence']));
    final activos = prestamos.where((p) => p.saldo > 0).length;
    final atrasadas = pendientes
        .where((c) => (c['vence'] as String).compareTo(hoy) < 0)
        .length;
    final visibles = prestamos.where((p) =>
        (estado == 'Todos' ||
            estado == 'Por cobrar' && p.saldo > 0 ||
            estado == 'Cobrados' && p.saldo == 0 ||
            estado == 'Vencidos' && p.estado == 'Atrasado') &&
        "${p.nombre} ${p.id} ${clientes.where((x) => x['id'] == p.datos['clienteId']).firstOrNull?['dni'] ?? ''}"
            .toLowerCase()
            .contains(filtro));
    final lista = clientes.where(
        (c) => '${c['nombre']} ${c['dni']}'.toLowerCase().contains(filtro));
    return [
      if (tab == 0) ...[
        Text('$negocio  ·  ${cuenta['estado']}',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        resumen('Saldo por cobrar', saldo,
            'Cobrado  ${dinero(total - saldo)}   ·   Total  ${dinero(total)}'),
        const SizedBox(height: 12),
        if (!ocultar && resumenApi.isNotEmpty)
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Cobrado del total pactado',
                            style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                            value: total > 0 ? 1 - saldo / total : 0,
                            minHeight: 9,
                            borderRadius: BorderRadius.circular(8)),
                        const SizedBox(height: 14),
                        Text(
                            "Capital prestado   ${dinero(resumenApi['capital'])}"),
                        Text(
                            "Interés pactado   ${dinero(resumenApi['ganancia'])}")
                      ]))),
        if (resumenApi.isNotEmpty)
          Card(
              child: Column(children: [
            ListTile(
                leading: const Icon(Icons.people_outline),
                title: Text('${clientes.length} clientes'),
                subtitle: Text(
                    '$activos préstamos activos · ${prestamos.length - activos} finalizados'),
                onTap: () => setState(() => tab = 1)),
            ListTile(
                leading: Icon(Icons.event_outlined,
                    color: atrasadas > 0
                        ? Theme.of(context).colorScheme.error
                        : null),
                title: Text('${pendientes.length} cuotas pendientes'),
                subtitle: Text('$atrasadas vencidas'),
                onTap: () => abrir(Agenda(prestamos)))
          ])),
        titulo('Accesos rápidos'),
        LayoutBuilder(builder: (context, box) {
          final columnas = box.maxWidth < 300
              ? 1
              : box.maxWidth >= 640
                  ? 3
                  : 2;
          return Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (texto, icono, accion)
                in <(String, IconData, VoidCallback)>[
              ('Préstamo', Icons.wallet_outlined, () => formulario('Préstamo')),
              ('Cliente', Icons.person_add_alt, () => formulario('Cliente')),
              ('Empeños', Icons.inventory_2_outlined, () => inventario()),
              ('Mensajes', Icons.chat_outlined, () => mensajes()),
              ('Agenda', Icons.calendar_month, () => abrir(Agenda(prestamos))),
              ('Mi negocio', Icons.storefront, () => abrir(Negocio(api)))
            ])
              SizedBox(
                  width: (box.maxWidth - 8 * (columnas - 1)) / columnas,
                  child: boton(texto, icono, accion))
          ]);
        }),
        ListTile(
            leading: const Icon(Icons.event_available),
            title: const Text('Hoy y en atraso'),
            trailing: Text(ocultar ? '••••' : dinero(vencido)),
            onTap: () => setState(() => tab = 3)),
        if (proximos.isNotEmpty) titulo('Próximos cobros'),
        for (final (p, c) in proximos.take(3))
          Card(
              child: ListTile(
                  title: Text(p.nombre),
                  subtitle: Text("Cuota ${c['numero']} · ${fecha(c['vence'])}"),
                  trailing:
                      Text(ocultar ? '••••' : dinero(c['monto'] - c['pagado'])),
                  onTap: () => setState(() => pid = p.id))),
        titulo('Últimos préstamos'),
        if (prestamos.isEmpty)
          const Text('Empieza registrando tu primer cliente.'),
        ...prestamos.take(5).map(tarjeta)
      ] else if (tab == 3) ...[
        resumen('Pendiente hasta hoy', vencido,
            '${cobros.length} préstamos con cuotas pendientes'),
        for (final p in cobros) ...[
          tarjeta(p),
          for (final c in p.pendientes(hoy))
            ListTile(
                title: Text('Cuota ${c['numero']}  ·  ${fecha(c['vence'])}'),
                trailing: Text(
                    ocultar ? '••••' : dinero(c['monto'] - c['pagado']),
                    style: TextStyle(
                        color: (c['vence'] as String)
                                    .compareTo(dia(DateTime.now())) <
                                0
                            ? Theme.of(context).colorScheme.error
                            : null)))
        ]
      ] else ...[
        TextFormField(
            key: ValueKey(tab),
            initialValue: filtro,
            decoration: const InputDecoration(
                hintText: 'Buscar', prefixIcon: Icon(Icons.search)),
            onChanged: (s) => setState(() => filtro = s.trim().toLowerCase())),
        if (tab == 1) ...[
          titulo('Clientes (${lista.length})'),
          for (final c in lista)
            Card(
                child: ListTile(
                    leading: avatar(c),
                    title: Text(c['nombre']),
                    subtitle:
                        Text('DNI ••••${(c['dni'] as String).substring(4)}'),
                    onTap: () => setState(() => cid = c['id'])))
        ] else ...[
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final e in ['Todos', 'Por cobrar', 'Cobrados', 'Vencidos'])
              ChoiceChip(
                  label: Text(e),
                  selected: estado == e,
                  onSelected: (_) => setState(() => estado = e))
          ]),
          titulo('Préstamos (${visibles.length})'),
          ...visibles.map(tarjeta)
        ]
      ]
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = prestamo, c = cliente;
    final tipo = p != null
        ? 'Pago'
        : c != null || tab == 2
            ? 'Préstamo'
            : 'Cliente';
    return PopScope(
        canPop: pid == null && cid == null,
        onPopInvokedWithResult: (ok, _) {
          if (!ok) atras();
        },
        child: Scaffold(
            appBar: AppBar(
                leading: pid == null && cid == null
                    ? null
                    : BackButton(onPressed: atras),
                title: Text(p != null
                    ? 'Préstamo #$pid'
                    : c != null
                        ? 'Ficha de cliente'
                        : 'Préstamo Rápido'),
                actions: [
                  IconButton(
                      tooltip: 'Reportes',
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => ReporteScreen(prestamos))),
                      icon: const Icon(Icons.bar_chart)),
                  IconButton(
                      onPressed: cargar, icon: const Icon(Icons.refresh)),
                  IconButton(
                      onPressed: widget.authService.logout,
                      icon: const Icon(Icons.logout))
                ]),
            body: RefreshIndicator(
                onRefresh: cargar,
                child: ListView(
                    key: ValueKey('$tab/$cid/$pid'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                    children: [
                      if (ocupado) const LinearProgressIndicator(),
                      if (error != '') Text(error),
                      if (p == null && c == null && resumenApi.isEmpty)
                        const SizedBox.shrink()
                      else
                        ...p != null
                            ? detalle(p)
                            : c != null
                                ? ficha(c)
                                : inicio()
                    ])),
            floatingActionButton:
                p?.saldo == 0 || ocupado || tab == 3 && p == null
                    ? null
                    : FloatingActionButton.extended(
                        onPressed: () => formulario(tipo),
                        icon: const Icon(Icons.add),
                        label: Text(tipo)),
            bottomNavigationBar: NavigationBar(
                selectedIndex: tab,
                onDestinationSelected: (i) => setState(() {
                      tab = i;
                      cid = null;
                      pid = null;
                      filtro = '';
                    }),
                destinations: const [
                  NavigationDestination(
                      icon: Icon(Icons.home_outlined), label: 'Inicio'),
                  NavigationDestination(
                      icon: Icon(Icons.people_outline), label: 'Clientes'),
                  NavigationDestination(
                      icon: Icon(Icons.wallet_outlined), label: 'Préstamos'),
                  NavigationDestination(
                      icon: Icon(Icons.calendar_month), label: 'Cobros')
                ])));
  }
}
