import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../models/prestamo.dart';
import '../services/recursos.dart';
import '../services/prestamo_service.dart';
import 'acceso.dart';
import 'bienes.dart';

class Negocio extends StatefulWidget {
  final PrestamoService api;
  const Negocio(this.api, {super.key});
  @override
  State<Negocio> createState() => _NegocioState();
}

class _NegocioState extends State<Negocio> {
  late final Datos d = {
    for (final k in ['negocio', 'telefono', 'ubicacion', 'ruc', 'sbs'])
      k: cuenta[k] ?? ''
  };
  final Datos preferencias = {...ajustes};
  Future<void> enviar(String ruta, Datos datos) async {
    await proteger(context, () async {
      cuenta = await widget.api.ejecutar(ruta,
          metodo: ruta == 'cuenta' ? 'PUT' : 'POST', datos: datos);
      if (datos.containsKey('ajustes')) ajustes = {...preferencias};
      if (mounted) {
        setState(() {});
        aviso(context, 'Cambios registrados');
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Mi negocio')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        encabezado(negocio,
            '#${cuenta['id']}  ·  ${cuenta['estado']}\nPrueba o plan vigente hasta ${cuenta['hasta']}'),
        const Text(
            'Suscripción simulada · 7 días de prueba. Sin cobros reales.'),
        boton('Renovar un mes · S/ 39.90', Icons.workspace_premium,
            () => enviar('cuenta/renovar', {})),
        ExpansionTile(title: const Text('Solicitar afiliación'), children: [
          const Text(
              'Solo información ficticia para el examen. La revisión interna no acredita inscripción ante la SBS.'),
          for (final k in d.keys.where((x) => x != 'constancia'))
            entrada(
                {
                  'negocio': 'Nombre comercial',
                  'telefono': 'Teléfono',
                  'ruc': 'RUC · 11 dígitos',
                  'ubicacion': 'Dirección comercial',
                  'sbs': 'Referencia de inscripción'
                }[k]!,
                d,
                k),
          boton(
              d['constancia'] == null
                  ? 'Adjuntar constancia'
                  : 'Cambiar constancia',
              Icons.attachment,
              () => proteger(context, () async {
                    final x = await imagen(context);
                    if (x != null) setState(() => d['constancia'] = x);
                  })),
          FilledButton(
              onPressed: () => enviar('cuenta', d),
              child: const Text('Enviar a revisión'))
        ]),
        ExpansionTile(
            title: const Text('Personalizar documentos y cobros'),
            children: [
              entrada('Yape / Plin', preferencias, 'billetera'),
              entrada('Cuenta bancaria', preferencias, 'banco'),
              entrada('Interés por defecto (%)', preferencias, 'tasa',
                  numero: true),
              entrada('Presentación del negocio', preferencias, 'saludo',
                  lineas: 3),
              for (final k in ['logo', 'firma'])
                ListTile(
                    title: Text(
                        k == 'logo' ? 'Logotipo' : 'Firma del representante'),
                    leading: (preferencias[k] ?? '') == ''
                        ? null
                        : Image.memory(base64Decode(preferencias[k]),
                            width: 60),
                    trailing: const Icon(Icons.edit),
                    onTap: () => proteger(context, () async {
                          final x = k == 'logo'
                              ? await imagen(context)
                              : await firma(context);
                          if (x != null) setState(() => preferencias[k] = x);
                        })),
              FilledButton(
                  onPressed: () =>
                      enviar('cuenta', {'ajustes': jsonEncode(preferencias)}),
                  child: const Text('Guardar preferencias'))
            ]),
        ListTile(
            leading: const Icon(Icons.fingerprint),
            title: const Text('Bloqueo al iniciar'),
            subtitle: const Text('Alternar autenticación del dispositivo'),
            onTap: () => proteger(context, () async {
                  final viejo = await caja.read(key: 'bloqueo');
                  if (await LocalAuthentication().authenticate(
                      localizedReason: 'Cambiar protección de la cartera')) {
                    await caja.write(
                        key: 'bloqueo', value: viejo == 'si' ? 'no' : 'si');
                    aviso(context, viejo == 'si' ? 'Desactivado' : 'Activado');
                  }
                })),
        boton(
            'Generar código de recuperación',
            Icons.key,
            () => proteger(context, () async {
                  final clave =
                      await clavePrivada(context, 'Confirma tu contraseña');
                  if (clave == null) return;
                  final r = await widget.api.ejecutar('cuenta/respaldo',
                      metodo: 'POST', datos: {'password': clave});
                  if (mounted)
                    await showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                                title:
                                    const Text('Guarda este código en privado'),
                                content: SelectableText(
                                    "Reemplaza cualquier código anterior y se usa una sola vez.\n\n${r['codigo']}"),
                                actions: [
                                  FilledButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('Entendido'))
                                ]));
                })),
        const ExpansionTile(
            title: Text('Términos y privacidad'), children: [Privacidad()]),
        Text('Aceptación registrada: ${cuenta['aceptado'] ?? 'pendiente'}')
      ]));
}

class Administracion extends StatefulWidget {
  final PrestamoService api;
  const Administracion(this.api, {super.key});
  @override
  State<Administracion> createState() => _AdministracionState();
}

class _AdministracionState extends State<Administracion> {
  List datos = [], eventos = [], denuncias = [];
  Datos precios = {};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      cargar();
    });
  }

  Future<void> cargar() => proteger(context, () async {
        datos = await widget.api.ejecutar('admin/negocios');
        eventos = await widget.api.ejecutar('admin/eventos');
        denuncias = await widget.api.ejecutar('admin/denuncias');
        precios = {
          ...referencias,
          ...await widget.api.ejecutar('catalogo') as Map
        };
        if (mounted) setState(() {});
      });
  @override
  Widget build(BuildContext context) => DefaultTabController(
      length: 4,
      child: Scaffold(
          appBar: AppBar(
              title: const Text('Administración'),
              actions: [
                IconButton(onPressed: cargar, icon: const Icon(Icons.refresh)),
                IconButton(
                    onPressed: widget.api.auth.logout,
                    icon: const Icon(Icons.logout))
              ],
              bottom: const TabBar(isScrollable: true, tabs: [
                Tab(text: 'Negocios'),
                Tab(text: 'Precios'),
                Tab(text: 'Reportes'),
                Tab(text: 'Auditoría')
              ])),
          body: TabBarView(children: [
            ListView(padding: const EdgeInsets.all(16), children: [
              encabezado('${datos.length} cuentas',
                  'Renovaciones simuladas en eventos recientes · ${dinero(3990 * eventos.where((e) => e['accion'] == 'Renovación simulada').length)}'),
              for (final n in datos)
                ExpansionTile(
                    leading: const CircleAvatar(
                        child: Icon(Icons.storefront_outlined)),
                    title: Text(n['negocio'] ?? n['nombre']),
                    subtitle: Text("#${n['id']} · ${n['estado']}"),
                    children: [
                      Text(
                          "${n['email']}\nRUC ${n['ruc'] ?? '-'} · SBS ${n['sbs'] ?? '-'}\n${n['ubicacion'] ?? ''} · ${n['telefono'] ?? ''}\nPlan hasta ${n['hasta']}"),
                      boton(
                          'Constancia',
                          Icons.image,
                          () => proteger(context, () async {
                                final s = (await widget.api.ejecutar(
                                    "admin/negocios/${n['id']}"))['constancia'];
                                if (s == '') throw Exception('Sin constancia');
                                if (mounted)
                                  showDialog(
                                      context: context,
                                      builder: (_) => Dialog(
                                          child:
                                              Image.memory(base64Decode(s))));
                              })),
                      Wrap(spacing: 8, runSpacing: 6, children: [
                        for (final e in [
                          'APROBADA DEMO',
                          'OBSERVADA',
                          'SUSPENDIDA',
                          'DEMO'
                        ])
                          TextButton(
                              onPressed: () => proteger(context, () async {
                                    final m =
                                        await preguntar(context, '$e · Motivo');
                                    if (m == null) return;
                                    await widget.api.ejecutar(
                                        "admin/negocios/${n['id']}",
                                        metodo: 'PUT',
                                        datos: {'estado': e, 'motivo': m});
                                    await cargar();
                                  }),
                              child: Text(e))
                      ])
                    ])
            ]),
            ListView(padding: const EdgeInsets.all(16), children: [
              const Text('Precios simulados en soles'),
              for (final k in precios.keys)
                entrada(k, precios, k, numero: true),
              FilledButton(
                  onPressed: () => proteger(context, () async {
                        await widget.api.ejecutar('admin/catalogo',
                            metodo: 'PUT',
                            datos: precios
                                .map((k, v) => MapEntry(k, int.parse('$v'))));
                        aviso(context, 'Catálogo actualizado');
                      }),
                  child: const Text('Guardar precios'))
            ]),
            for (final lista in [denuncias, eventos])
              ListView(children: [
                if (lista.isEmpty) const ListTile(title: Text('Sin registros')),
                for (final e in lista)
                  ListTile(
                      title: Text("#${e['id']} · ${e['accion']}"),
                      subtitle: Text(
                          "${e['titular']} · ${e['fecha']}\n${e['detalle'] ?? ''}"))
              ])
          ])));
}
