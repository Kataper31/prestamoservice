import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prestamorapido_app/screens/prestamo_form_screen.dart';
import 'package:prestamorapido_app/services/prestamo_service.dart';
import 'package:prestamorapido_app/services/auth_service.dart';
import 'package:prestamorapido_app/services/secure_storage_service.dart';

void main() {
  testWidgets('Ubicación opcional, cancelar, aceptar y editar', (t) async {
    const channel = MethodChannel('rapido/ubicacion');
    var llamadas = 0;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel,
        (c) async {
      llamadas++;
      if (llamadas == 1)
        throw PlatformException(code: 'ubicacion', message: 'Permiso denegado');
      return {'texto': 'Calle de ensayo', 'metros': 9.0};
    });
    final api =
        PrestamoService(AuthService(storageService: SecureStorageService()));
    await t.pumpWidget(MaterialApp(
        home: Formulario(api, 'Cliente', const [],
            original: const {'id': 1, 'direccion': 'Anterior'})));
    Future<void> tocar(String texto) async {
      final f = find.text(texto);
      await Scrollable.ensureVisible(t.element(f), alignment: 0.5);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    expect(llamadas, 0);
    for (final opcion in ['denegar', 'Cancelar', 'Usar dirección']) {
      await tocar('Usar mi ubicación');
      await tocar('Consultar ubicación');
      if (opcion == 'denegar') {
        expect(find.text('Permiso denegado'), findsOneWidget);
        await t.pump(const Duration(seconds: 5));
        await t.pumpAndSettle();
      } else {
        await tocar(opcion);
      }
      expect(
          find.text(
              opcion == 'Usar dirección' ? 'Calle de ensayo' : 'Anterior'),
          findsOneWidget);
    }
    await t.enterText(find.byType(TextFormField).at(3), 'Calle corregida');
    expect(find.text('Calle corregida'), findsOneWidget);
  });
}
