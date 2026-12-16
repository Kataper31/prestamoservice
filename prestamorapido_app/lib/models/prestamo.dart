typedef Datos = Map<String, dynamic>;
String dinero(int n) => 'S/ ${(n / 100).toStringAsFixed(2)}';
String dia(DateTime d) => d.toIso8601String().substring(0, 10);
String fecha(String iso) => iso.split('-').reversed.join('/');
int? centimos(String texto) {
  final s = texto.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(s)) return null;
  final p = s.split('.');
  return int.parse(p.first) * 100 +
      (p.length == 1 ? 0 : int.parse(p.last.padRight(2, '0')));
}

class Prestamo {
  final Datos datos;
  Prestamo(this.datos);
  int get id => datos['id'];
  int get saldo => datos['saldo'];
  int get total => datos['total'];
  String get nombre => datos['nombre'];
  List<Datos> get cuotas => (datos['cuotas'] as List).cast<Datos>();
  List<Datos> get pagos => (datos['pagos'] as List).cast<Datos>();
  Iterable<Datos> pendientes(String hasta) => cuotas.where(
      (c) => c['monto'] > c['pagado'] && hasta.compareTo(c['vence']) >= 0);
  String get estado => saldo == 0
      ? 'Cancelado'
      : pendientes(dia(DateTime.now().subtract(const Duration(days: 1))))
              .isNotEmpty
          ? 'Atrasado'
          : 'Vigente';
}
