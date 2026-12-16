import '../tema.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/recursos.dart';
import '../services/auth_service.dart';
import '../services/prestamo_service.dart';
import '../config/api_config.dart';
import 'cartera_screen.dart';
import 'negocio.dart';

const caja = FlutterSecureStorage();

class Bienvenida extends StatefulWidget {
  final Widget child;
  const Bienvenida({super.key, required this.child});
  @override
  State<Bienvenida> createState() => _BienvenidaState();
}

class _BienvenidaState extends State<Bienvenida> {
  int paso = -1;
  final acepto = [false, false, false];
  @override
  void initState() {
    super.initState();
    caja.read(key: 'legal3').then((s) {
      if (mounted) setState(() => paso = s == 'si' ? 3 : 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (paso == 3) return widget.child;
    if (paso < 0) return const Scaffold(body: Center(child: Marca()));
    final ultimo = paso == 2;
    return Scaffold(
        body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(24), children: [
      const Marca(),
      const SizedBox(height: 24),
      const Text('PRÉSTAMO RÁPIDO     /     03',
          style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold)),
      const SizedBox(height: 24),
      LinearProgressIndicator(value: (paso + 1) / 3),
      const SizedBox(height: 30),
      Icon(
          [
            Icons.account_balance_wallet_outlined,
            Icons.inventory_2_outlined,
            Icons.shield_outlined
          ][paso],
          size: 92,
          color: Theme.of(context).colorScheme.primary),
      const SizedBox(height: 28),
      encabezado(
          ['Tu cartera al día', 'Objetos en custodia', 'Uso responsable'][paso],
          [
            'Organiza tus cobros y comparte un cronograma con cada cliente.',
            'Registra una garantía, simula su valor y conserva el acuerdo.',
            'Entorno académico · Versión 3.0'
          ][paso]),
      if (!ultimo)
        const Text(
            'Usa datos ficticios. Este prototipo no desembolsa dinero ni valida inscripciones ante la SBS.'),
      if (ultimo) ...[
        const Privacidad(),
        for (int i = 0; i < 3; i++)
          CheckboxListTile(
              value: acepto[i],
              onChanged: (v) => setState(() => acepto[i] = v!),
              title: Text([
                'Acepto las condiciones de uso',
                'He leído el aviso de privacidad',
                'Usaré exclusivamente datos ficticios y con fines lícitos'
              ][i]))
      ],
      const SizedBox(height: 22),
      FilledButton(
          onPressed: ultimo && acepto.contains(false)
              ? null
              : () async {
                  if (ultimo) await caja.write(key: 'legal3', value: 'si');
                  if (mounted) setState(() => paso++);
                },
          child: Text(ultimo ? 'Aceptar y continuar' : 'Continuar')),
      if (paso > 0)
        TextButton(
            onPressed: () => setState(() => paso--),
            child: const Text('Atrás')),
      if (ultimo)
        TextButton(
            onPressed: () => setState(() {
                  paso = 0;
                  acepto.fillRange(0, 3, false);
                }),
            child: const Text('Rechazar y volver'))
    ])));
  }
}

class Privacidad extends StatelessWidget {
  const Privacidad({super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
        const Text(
            'Prohibido intimidar, divulgar deudas, cobrar de manera abusiva o utilizar información ajena sin autorización. La aceptación no habilita actividades financieras. Las cuentas pueden suspenderse por uso indebido.\n\nLa API almacena cuentas, contactos, documentos, fotografías, firmas, pagos y registros de actividad en PostgreSQL para gestionar la cartera del negocio y atender reportes. El token se guarda en el dispositivo. El administrador revisa afiliaciones y reportes. Las imágenes se eligen manualmente y compartir archivos los entrega a la app seleccionada.\n\nConservación de prueba hasta eliminar la base del ejercicio. Para solicitar acceso, rectificación, cancelación u oposición utiliza el canal reservado e indica el código del negocio. El operador debe informar al cliente antes de registrar datos y acreditar la autorización cuando proceda.'),
        TextButton(
            onPressed: () =>
                launchUrl(Uri.parse('${ApiConfig.baseUrl}/denuncias')),
            child: const Text('Abrir canal reservado'))
      ]);
}

class Acceso extends StatefulWidget {
  final AuthService auth;
  const Acceso(this.auth, {super.key});
  @override
  State<Acceso> createState() => _AccesoState();
}

class _AccesoState extends State<Acceso> {
  bool listo = false, advertido = false;
  String? error;
  Timer? reloj;
  late final api = PrestamoService(widget.auth);
  @override
  void initState() {
    super.initState();
    widget.auth.addListener(vigilar);
    entrar();
    reloj = Timer.periodic(const Duration(seconds: 15), (_) {
      final segundos =
          widget.auth.expirationDate?.difference(DateTime.now()).inSeconds ?? 0;
      if (segundos <= 0) {
        Navigator.of(context).popUntil((r) => r.isFirst);
        widget.auth.logout();
      } else if (segundos <= 300 && !advertido) {
        avisar();
        advertido = true;
      }
    });
  }

  void vigilar() {
    if (mounted && !widget.auth.isAuthenticated) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      cuenta = {};
      ajustes = {};
    }
  }

  void avisar() => aviso(context,
      'La sesión vence en menos de cinco minutos. Guarda tus cambios.');
  @override
  void dispose() {
    widget.auth.removeListener(vigilar);
    reloj?.cancel();
    super.dispose();
  }

  Future<void> entrar() async {
    try {
      if (await caja.read(key: 'bloqueo') == 'si' &&
          !await LocalAuthentication().authenticate(
              localizedReason: 'Confirma tu identidad para abrir tu cartera'))
        throw Exception('Acceso bloqueado');
      cuenta = await api.ejecutar('cuenta');
      if (cuenta['versionLegal'] != '3.0')
        await api.ejecutar('cuenta', metodo: 'PUT', datos: {'version': '3.0'});
      ajustes = jsonDecode(cuenta['ajustes'] ?? '{}');
      if (cuenta['estado'] == 'SUSPENDIDA')
        throw Exception('Cuenta suspendida. Contacta con administración.');
      if (mounted) setState(() => listo = true);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (listo)
      return cuenta['rol'] == 'ADMIN'
          ? Administracion(api)
          : CarteraScreen(authService: widget.auth);
    return Scaffold(
        body: SafeArea(
            child: Center(
                child: error == null
                    ? const CircularProgressIndicator()
                    : Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(error!),
                        FilledButton(
                            onPressed: entrar, child: const Text('Reintentar')),
                        TextButton(
                            onPressed: widget.auth.logout,
                            child: const Text('Cerrar sesión'))
                      ]))));
  }
}
