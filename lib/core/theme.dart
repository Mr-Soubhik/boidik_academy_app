import 'package:material_ui/material_ui.dart';

const _deep = Color(0xFF14452F);
const _mid = Color(0xFF2F7D4F);
const _light = Color(0xFFEAF4EC);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: _mid,
    brightness: Brightness.light,
  ).copyWith(
    primary: _mid,
    onPrimary: Colors.white,
    primaryContainer: _light,
    onPrimaryContainer: _deep,
    surface: Colors.white,
    onSurface: _deep,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: _deep,
      foregroundColor: _light,
      centerTitle: false,
    ),
  );
}
