import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/recursos.dart';
import '../services/prestamo_service.dart';
import '../models/prestamo.dart';

class Planes extends StatefulWidget {
  final PrestamoService api;
  final Prestamo p;
  const Planes(this.api, this.p, {super.key});
  @override
  State<Planes> createState() => _PlanesState();
}

class _PlanesState extends State<Planes> {
  final Datos d = {
    'cantidad': '4',
    'dias': '7',
    'primero': dia(DateTime.now().add(const Duration(days: 7))),
    'mora': '0',
    'tasa': '0'
  };
  bool ok = false, guardando = false;
  late final historial = widget.api.ejecutar('prestamos/${widget.p.id}/planes');
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final n = int.tryParse(d['cantidad']) ?? 0;
    final dias = int.tryParse(d['dias']) ?? 0;
    final vencido = p
        .pendientes(dia(DateTime.now()))
        .fold<int>(0, (s, q) => s + (q['monto'] as int) - (q['pagado'] as int));
    final costo =
        (vencido * (int.tryParse(d['mora']) ?? 0) * (centimos(d['tasa']) ?? 0) +
                5000) ~/
            10000;
    return Scaffold(
        appBar: AppBar(title: const Text('Acuerdos de pago')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          encabezado(dinero(p.saldo), 'Saldo a distribuir · Sin deuda nueva'),
          ExpansionTile(
              leading: const Icon(Icons.schedule_outlined),
              title: const Text('Simular atraso'),
              children: [
                entrada('Días simulados', d, 'mora',
                    numero: true, cambio: () => setState(() {})),
                entrada('Tasa diaria hipotética (%)', d, 'tasa',
                    numero: true, cambio: () => setState(() {})),
                Text(
                    'Sobre cuotas vencidas y de hoy: ${dinero(vencido)}\nCosto simple: ${dinero(costo)}\nTotal simulado: ${dinero(p.saldo + costo)}. No modifica el saldo ni autoriza el cobro.')
              ]),
          entrada('Cuotas nuevas', d, 'cantidad',
              numero: true, cambio: () => setState(() {})),
          entrada('Cada cuántos días', d, 'dias',
              numero: true, cambio: () => setState(() {})),
          ListTile(
              title: const Text('Primer vencimiento'),
              subtitle: Text(fecha(d['primero'])),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final v = await showDatePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2100));
                if (v != null) setState(() => d['primero'] = dia(v));
              }),
          if (n > 0)
            Text(
                'Cuota ${dinero(p.saldo ~/ n)} · Última ${dinero(p.saldo ~/ n + p.saldo % n)}\nInterés adicional S/ 0.00'),
          entrada('Motivo y condiciones del acuerdo', d, 'motivo', lineas: 3),
          boton(d['firma'] == null ? 'Firma del cliente' : 'Firma registrada',
              Icons.draw, () async {
            final s = await firma(context);
            if (s != null) setState(() => d['firma'] = s);
          }),
          CheckboxListTile(
              value: ok,
              onChanged: (v) => setState(() => ok = v!),
              title: const Text('Ambas partes aprobaron el nuevo calendario')),
          FilledButton(
              onPressed: !ok || guardando
                  ? null
                  : () async {
                      setState(() => guardando = true);
                      await proteger(context, () async {
                        await widget.api.ejecutar('prestamos/${p.id}/planes',
                            metodo: 'POST',
                            datos: {
                              'saldo': p.saldo,
                              'cantidad': n,
                              'dias': dias,
                              'primero': d['primero'],
                              'motivo': d['motivo'],
                              'firma': d['firma'],
                              'confirmado': ok
                            });
                        if (mounted) Navigator.pop(context);
                      });
                      if (mounted) setState(() => guardando = false);
                    },
              child: const Text('Guardar reprogramación')),
          FutureBuilder(
              future: historial,
              builder: (c, s) => Column(children: [
                    for (final r in s.data ?? [])
                      ExpansionTile(
                          title: Text('Plan desde ${fecha(r['primero'])}'),
                          subtitle: Text(r['motivo']),
                          children: [
                            boton(
                                'Acuerdo PDF',
                                Icons.picture_as_pdf,
                                () => proteger(
                                    context,
                                    () => documento('Reprogramación #${p.id}',
                                        '${p.nombre}\n${r['motivo']}\n${dinero(r['saldo'])} en ${r['cantidad']} cuotas cada ${r['dias']} días desde ${r['primero']}. Sin interés adicional.',
                                        rubrica: r['firma']))),
                            const Text('Cuotas anteriores'),
                            for (final q in jsonDecode(r['anterior']))
                              ListTile(
                                  title: Text(fecha(q['vence'])),
                                  subtitle:
                                      Text('Abonado ${dinero(q['pagado'])}'),
                                  trailing: Text(dinero(q['monto'])))
                          ])
                  ]))
        ]));
  }
}
