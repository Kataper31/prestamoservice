import 'package:prestamorapido_app/screens/bienes.dart';
import 'package:prestamorapido_app/services/imagen_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prestamorapido_app/models/prestamo.dart';
import 'package:prestamorapido_app/screens/prestamo_form_screen.dart';
import 'package:prestamorapido_app/services/prestamo_service.dart';
import 'package:prestamorapido_app/services/auth_service.dart';
import 'package:prestamorapido_app/services/secure_storage_service.dart';

void main() {
  test('Preguntas y tasación simulada', () {
    expect(preguntas('Celular'), contains('RAM'));
    expect(preguntas('Joya'), contains('peso'));
    expect(valorar(60000, 25), 45000);
  });
  testWidgets('Oferta de ejemplo editable', (tester) async {
    final servicio =
        PrestamoService(AuthService(storageService: SecureStorageService()));
    await tester.pumpWidget(MaterialApp(
        home: Tasacion(
            servicio,
            const [
              {'id': 1, 'nombre': 'Jorge'}
            ],
            const [],
            null,
            null)));
    await tester.tap(find.text('Simular reconocimiento'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Samsung Galaxy A54'), findsOneWidget);
  });
  testWidgets('Cronograma de 41 semanas y recibo PNG', (tester) async {
    final p = Prestamo({
      'id': 1,
      'nombre': 'Luz',
      'total': 4100,
      'saldo': 4100,
      'cuotas': [
        for (int i = 1; i <= 41; i++)
          {'numero': i, 'vence': '2026-01-01', 'monto': 100, 'pagado': 0}
      ]
    });
    await tester.runAsync(() async {
      final archivos = await ImagenService.generar(p);
      expect(archivos.length, 2);
      expect(ImagenService.nombrePng(p, null, 1), 'prestamo_1_2.png');
      expect(ImagenService.nombrePng(p, {'id': 8}, 0), 'recibo_1_8_1.png');
      final recibos = await ImagenService.generar(
          p, {'id': 1, 'monto': 100, 'metodo': 'Yape', 'fecha': '2026-01-01'});
      for (final f in [...archivos, ...recibos]) {
        expect((await f.readAsBytes()).take(4), [137, 80, 78, 71]);
      }
    });
  });
  test('Importes exactos', () {
    expect(centimos('123,45'), 12345);
    expect(centimos('0.1'), 10);
    expect(centimos('0.013'), isNull);
  });
  testWidgets('Vista previa de interés manual', (tester) async {
    final servicio =
        PrestamoService(AuthService(storageService: SecureStorageService()));
    await tester.pumpWidget(MaterialApp(
        home: Formulario(
            servicio,
            'Préstamo',
            const [
              {'id': 1, 'nombre': 'Rosa'}
            ],
            cliente: 1)));
    await tester.enterText(find.byType(TextFormField).first, '100');
    await tester.enterText(find.byType(TextFormField).at(1), '12,50');
    await tester.pump();
    expect(find.textContaining('112.50'), findsOneWidget);
  });
}
