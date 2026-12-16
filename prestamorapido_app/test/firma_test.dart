import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prestamorapido_app/services/recursos.dart';
import 'package:signature/signature.dart';

void main() {
  testWidgets('Firma en móvil estrecho', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => t.binding.setSurfaceSize(null));
    String? resultado;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (c) => TextButton(
                    onPressed: () async {
                      resultado = await firma(c);
                    },
                    child: const Text('Abrir'))))));
    t.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(t.view.resetViewInsets);
    await t.tap(find.text('Abrir'));
    await t.pumpAndSettle();
    expect(find.byType(Signature), findsOneWidget);
    await t.drag(find.byType(Signature), const Offset(45, 20));
    final pad = t.widget<Signature>(find.byType(Signature)).controller;
    expect(pad.isNotEmpty, true);
    await t.tap(find.text('Limpiar'));
    await t.pump();
    expect(pad.isEmpty, true);
    await t.tap(find.text('Cancelar'));
    await t.pumpAndSettle();
    expect(find.byType(Signature), findsNothing);
    expect(resultado, isNull);
    await t.tap(find.text('Abrir'));
    await t.pumpAndSettle();
    await t.drag(find.byType(Signature), const Offset(60, 32));
    await t.runAsync(() async {
      await t.tap(find.text('Guardar'));
      for (var i = 0; i < 100 && resultado == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    await t.pumpAndSettle();
    expect(resultado, startsWith('iVBOR'));
  });
}
