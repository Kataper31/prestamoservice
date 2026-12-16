import 'package:flutter/material.dart';

const marino = Color(0xff102B50);
const azul = Color(0xff195AC4);
const jade = Color(0xff007956);

class Marca extends StatelessWidget {
  const Marca({super.key});
  @override
  Widget build(BuildContext context) => Center(
      child: Container(
          width: 76,
          height: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [azul, marino])),
          child: const Stack(children: [
            Text('PR ',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -2,
                    fontSize: 32)),
            Positioned(
                right: 0,
                bottom: 0,
                child: Icon(Icons.north_east_rounded,
                    color: Color(0xff55E8B3), size: 20))
          ])));
}

ThemeData tema(Brightness brillo) {
  final oscuro = brillo == Brightness.dark;
  final fondo = oscuro ? const Color(0xff091424) : const Color(0xffF2F5FA);
  final panel = oscuro ? const Color(0xff14243B) : Colors.white;
  final borde = oscuro ? const Color(0xff31435C) : const Color(0xffDCE4EF);
  final esquema = ColorScheme.fromSeed(seedColor: azul, brightness: brillo)
      .copyWith(
          surface: panel,
          primary: oscuro ? const Color(0xffA6C9FF) : azul,
          onPrimary: oscuro ? marino : Colors.white,
          secondary: oscuro ? const Color(0xff61E1B4) : jade,
          onSurface: oscuro ? Colors.white : marino,
          outlineVariant: borde,
          secondaryContainer:
              oscuro ? const Color(0xff204679) : const Color(0xffDCEAFF));
  final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final campo = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: borde));
  return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: fondo,
      appBarTheme: const AppBarTheme(
          backgroundColor: marino,
          foregroundColor: Colors.white,
          centerTitle: false,
          titleTextStyle: TextStyle(
              color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700),
          surfaceTintColor: Colors.transparent),
      cardTheme: CardThemeData(
          color: panel,
          elevation: 0,
          margin: const EdgeInsets.symmetric(vertical: 6),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: borde))),
      listTileTheme: ListTileThemeData(
          iconColor: esquema.primary,
          shape: forma,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 3)),
      inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: panel,
          border: campo,
          enabledBorder: campo,
          focusedBorder: campo.copyWith(
              borderSide: BorderSide(color: esquema.primary, width: 2))),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: jade, foregroundColor: Colors.white, elevation: 3),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              backgroundColor: jade,
              foregroundColor: Colors.white,
              minimumSize: const Size(64, 48),
              shape: forma)),
      elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
              backgroundColor: jade,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: forma,
              minimumSize: const Size(64, 48))),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              backgroundColor: panel,
              side: BorderSide(color: borde),
              shape: forma,
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12))),
      navigationBarTheme: NavigationBarThemeData(
          backgroundColor: panel,
          height: 72,
          indicatorColor: esquema.secondaryContainer,
          labelTextStyle: WidgetStatePropertyAll(TextStyle(
              color: esquema.onSurface,
              fontWeight: FontWeight.w600,
              fontSize: 12))),
      dialogTheme: DialogThemeData(
          backgroundColor: panel,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
      bottomSheetTheme:
          BottomSheetThemeData(backgroundColor: panel, showDragHandle: true),
      snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: marino,
          contentTextStyle: const TextStyle(color: Colors.white),
          shape: forma),
      progressIndicatorTheme: ProgressIndicatorThemeData(
          color: esquema.secondary, linearTrackColor: borde));
}
