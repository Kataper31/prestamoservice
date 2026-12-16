import '../services/recursos.dart';
import 'package:flutter/material.dart';
import '../models/prestamo.dart';

class ReporteScreen extends StatefulWidget {
  final List<Prestamo> prestamos;
  const ReporteScreen(this.prestamos, {super.key});
  @override
  State<ReporteScreen> createState() => _ReporteState();
}

class _ReporteState extends State<ReporteScreen> {
  DateTimeRange? rango;
  bool incluye(String fechaIso) =>
      rango == null ||
      (fechaIso.compareTo(dia(rango!.start)) >= 0 &&
          fechaIso.compareTo(dia(rango!.end)) <= 0);
  @override
  Widget build(BuildContext context) {
    final lista = widget.prestamos.where((p) => incluye(p.datos['inicio']));
    final capital =
        lista.fold<int>(0, (s, p) => s + (p.datos['capital'] as int));
    final total = lista.fold<int>(0, (s, p) => s + p.total);
    final metodos = <String, int>{};
    int recibido = 0;
    for (final p in widget.prestamos) {
      for (final a in p.pagos) {
        if (a['motivo'] != null || !incluye(a['fecha'])) continue;
        final int monto = a['monto'];
        recibido += monto;
        metodos[a['metodo']] = (metodos[a['metodo']] ?? 0) + monto;
      }
    }
    Widget fila(String texto, int valor) => ListTile(
        title: Text(texto),
        trailing: Text(dinero(valor),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)));
    return Scaffold(
        appBar: AppBar(title: const Text('Reporte de movimientos')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          encabezado(dinero(recibido),
              'Total aplicado · ${metodos.length} medios de pago'),
          OutlinedButton.icon(
              onPressed: () async {
                final fechas = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2200),
                    initialDateRange: rango);
                if (mounted && fechas != null) setState(() => rango = fechas);
              },
              icon: const Icon(Icons.date_range),
              label: Text(rango == null
                  ? 'Seleccionar periodo'
                  : '${fecha(dia(rango!.start))} — ${fecha(dia(rango!.end))}')),
          if (rango != null)
            TextButton(
                onPressed: () => setState(() => rango = null),
                child: const Text('Todo el historial')),
          boton(
              'Informe PDF',
              Icons.picture_as_pdf,
              () => proteger(
                  context,
                  () => documento('Reporte de cartera',
                      'Periodo: ${rango == null ? 'Historial completo' : '${dia(rango!.start)} a ${dia(rango!.end)}'}\nCapital: ${dinero(capital)}\nInterés pactado: ${dinero(total - capital)}\nTotal aplicado: ${dinero(recibido)}\n${metodos.entries.map((e) => "${e.key}: ${dinero(e.value)}").join('\n')}'))),
          const SizedBox(height: 20),
          Text('Préstamos iniciados (${lista.length})',
              style: Theme.of(context).textTheme.titleLarge),
          Card(
              child: Column(children: [
            fila('Capital prestado', capital),
            fila('Interés pactado', total - capital),
            fila('Total pactado', total)
          ])),
          const SizedBox(height: 20),
          Text('Pagos recibidos',
              style: Theme.of(context).textTheme.titleLarge),
          Card(
              child: Column(children: [
            for (final e in metodos.entries) ...[
              fila(e.key, e.value),
              LinearProgressIndicator(
                  value: recibido == 0 ? 0 : e.value / recibido, minHeight: 8)
            ],
            const Divider(),
            fila(
                'Cobro monetario', recibido - (metodos['Dación en pago'] ?? 0)),
            fila('Total aplicado', recibido)
          ])),
          const Text(
              'Se consideran los pagos activos por fecha de cobro, incluso de préstamos iniciados antes del periodo.')
        ]));
  }
}
