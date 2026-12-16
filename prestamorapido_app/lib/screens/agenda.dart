import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as zonas;
import 'package:timezone/timezone.dart' as tz;
import '../models/prestamo.dart';
import '../services/recursos.dart';

class Agenda extends StatefulWidget {
  final List<Prestamo> lista;
  const Agenda(this.lista, {super.key});
  @override
  State<Agenda> createState() => _AgendaState();
}

class _AgendaState extends State<Agenda> {
  DateTime actual = DateTime.now();
  Future<void> programar() async {
    zonas.initializeTimeZones();
    final local = tz.getLocation('America/Lima');
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/rapido')));
    final permiso = await plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    if (permiso != true)
      throw Exception('Habilita las notificaciones para recibir avisos');
    final fechas = widget.lista
        .expand((p) => p.cuotas)
        .where((q) => q['monto'] > q['pagado'])
        .map((q) => q['vence'] as String)
        .toSet()
        .toList()
      ..sort();
    await plugin.cancelAll();
    int n = 0;
    for (final f in fechas) {
      final d = DateTime.parse(f);
      final hora = tz.TZDateTime(local, d.year, d.month, d.day, 9);
      if (hora.isBefore(tz.TZDateTime.now(local))) continue;
      await plugin.zonedSchedule(
          ++n,
          'Préstamo Rápido',
          'Consulta los vencimientos previstos para hoy.',
          hora,
          const NotificationDetails(
              android:
                  AndroidNotificationDetails('agenda', 'Agenda de cobros')),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle);
      if (n >= 60) break;
    }
    aviso(context,
        '$n recordatorios programados. Actualiza al cambiar el cronograma.');
  }

  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: AppBar(title: const Text('Calendario de cobros')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
            child: CalendarDatePicker(
                initialDate: actual,
                firstDate: DateTime(1900),
                lastDate: DateTime(2500),
                onDateChanged: (v) => setState(() => actual = v))),
        boton('Actualizar avisos · 9 a. m. Perú', Icons.notifications_active,
            () => proteger(context, programar)),
        const Text(
            'Hasta 60 fechas futuras. Los avisos son aproximados y no contienen nombres ni importes.'),
        const SizedBox(height: 16),
        Text('Cuotas del ${fecha(dia(actual))}',
            style: Theme.of(c).textTheme.titleMedium),
        if (!widget.lista
            .any((p) => p.cuotas.any((q) => q['vence'] == dia(actual))))
          const ListTile(
              leading: Icon(Icons.event_available),
              title: Text('Sin cuotas para este día')),
        for (final p in widget.lista)
          for (final q in p.cuotas)
            if (q['vence'] == dia(actual))
              ListTile(
                  title: Text(p.nombre),
                  subtitle: Text('Cuota ${q['numero']}'),
                  trailing: Text(dinero(q['monto'] - q['pagado'])))
      ]));
}
