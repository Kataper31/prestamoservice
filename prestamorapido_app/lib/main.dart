import 'tema.dart';
import 'package:flutter/material.dart';

import 'screens/acceso.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/secure_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storageService = SecureStorageService();
  final authService = AuthService(storageService: storageService);
  await authService.restoreSession();

  runApp(PrestamoRapidoApp(authService: authService));
}

class PrestamoRapidoApp extends StatelessWidget {
  final AuthService authService;

  const PrestamoRapidoApp({
    super.key,
    required this.authService,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Préstamo Rápido',
      themeMode: ThemeMode.system,
      theme: tema(Brightness.light),
      darkTheme: tema(Brightness.dark),
      home: Bienvenida(
          child: ListenableBuilder(
        listenable: authService,
        builder: (context, _) {
          if (authService.isAuthenticated) {
            return Acceso(authService);
          }
          return LoginScreen(authService: authService);
        },
      )),
    );
  }
}
