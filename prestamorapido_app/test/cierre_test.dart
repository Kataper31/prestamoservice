import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prestamorapido_app/models/prestamo.dart';
import 'package:prestamorapido_app/screens/bienes.dart';
import 'package:prestamorapido_app/services/prestamo_service.dart';

class Api implements PrestamoService {
  int saldo = 100, cierres = 0;
  final Datos b = {
    'id': 1,
    'prestamoId': 2,
    'nombre': 'Cliente',
    'objeto': 'Reloj',
    'tipo': 'GARANTIA',
    'estado': 'En custodia',
    'fotos': '[]',
    'oferta': 100,
    'valor': 100,
    'excedente': 0
  };
  @override
  Future<dynamic> ejecutar(String ruta,
      {String metodo = 'GET', Datos? datos}) async {
    if (ruta == 'bienes')
      return [
        b,
        {...b, 'id': 3, 'prestamoId': 4}
      ];
    if (ruta == 'prestamos/2') return {'id': 2, 'saldo': saldo};
    if (ruta == 'bienes/1/cerrar') {
      cierres++;
      b.addAll({'estado': 'Devuelto', 'cerrado': '2026-12-16'});
    }
    return {...b};
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  testWidgets('Custodia, saldo y devolución confirmada', (t) async {
    final api = Api();
    await t.pumpWidget(MaterialApp(
        home: Inventario(api, [], [], credito: Prestamo({'id': 2}))));
    await t.pumpAndSettle();
    expect(find.textContaining('1 en custodia'), findsOneWidget);
    await t.tap(find.textContaining('Reloj'));
    await t.pumpAndSettle();
    final boton = find.text('Registrar devolución del bien');
    await t.ensureVisible(boton);
    await t.pumpAndSettle();
    await t.tap(boton);
    await t.pumpAndSettle();
    expect(find.textContaining('Saldo pendiente: S/ 1.00'), findsOneWidget);
    expect(find.text('Confirmar'), findsNothing);
    await t.tap(find.text('Consultar saldo'));
    await t.pumpAndSettle();
    expect(find.textContaining('Saldo sin cambios'), findsOneWidget);
    expect(find.text('Devolver objeto'), findsOneWidget);
    await t.tap(find.text('Registrar pago'));
    await t.pumpAndSettle();
    expect(find.text('Abono en soles'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(api.cierres, 0);
    api.saldo = 0;
    await t.tap(find.text('Consultar saldo'));
    await t.pumpAndSettle();
    await t.tap(find.text('Confirmar'));
    await t.pumpAndSettle();
    expect(api.cierres, 0);
    await t.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        'Entrega presencial');
    await t.tap(find.text('Confirmar'));
    await t.pumpAndSettle();
    expect(api.cierres, 1);
    expect(find.textContaining('0 en custodia'), findsOneWidget);
    expect(find.text('Cliente\nDevuelto'), findsOneWidget);
  });
}
