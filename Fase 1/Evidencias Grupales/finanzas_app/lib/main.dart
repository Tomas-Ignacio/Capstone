import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'screens/home_screen.dart';
import 'ui/aurora_background.dart';
import 'ui/finanzas_palette.dart';

void main() {
  // sqflite funciona de forma nativa en Android/iOS/macOS, pero Windows y
  // Linux necesitan la implementación FFI. Sin esto la primera consulta a la
  // base de datos queda sin un plugin disponible en escritorio.
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  runApp(const FinanzasApp());
}

class FinanzasApp extends StatelessWidget {
  const FinanzasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mis Finanzas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Roboto',
        primaryColor: FinanzasPalette.cyan,
        colorScheme: const ColorScheme.dark(
          primary: FinanzasPalette.cyan,
          secondary: FinanzasPalette.violet,
          surface: FinanzasPalette.surfaceStrong,
          error: FinanzasPalette.expense,
        ),
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: FinanzasPalette.text,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Color(0xCC0A1218),
          indicatorColor: Color(0x2600FFFF),
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: FinanzasPalette.textMuted,
            ),
          ),
          iconTheme: WidgetStatePropertyAll(
            IconThemeData(color: FinanzasPalette.textMuted),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: FinanzasPalette.surfaceStrong,
          hintStyle: const TextStyle(color: FinanzasPalette.textMuted),
          labelStyle: const TextStyle(color: FinanzasPalette.textMuted),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: FinanzasPalette.divider),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: FinanzasPalette.divider),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: FinanzasPalette.cyan,
              width: 1.4,
            ),
          ),
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: FinanzasPalette.surfaceStrong,
          titleTextStyle: TextStyle(
            color: FinanzasPalette.text,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
          contentTextStyle: TextStyle(color: FinanzasPalette.textMuted),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: FinanzasPalette.surfaceStrong,
          surfaceTintColor: Colors.transparent,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            // Prioritize comfortable reading on compact phones. Individual
            // widgets still use hierarchy, but no screen falls back to tiny text.
            textScaler: mediaQuery.textScaler.clamp(minScaleFactor: 1.25),
          ),
          child: AuroraBackground(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}
