import 'package:material_ui/material_ui.dart';

ThemeData songbookTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xff593726), brightness: brightness,
  ).copyWith(
    surface: dark ? const Color(0xff141210) : Colors.white,
    onSurface: dark ? const Color(0xfff4eee9) : const Color(0xff2b211c),
    surfaceContainerLow: dark ? const Color(0xff211b17) : const Color(0xfffaf6f2),
    primary: dark ? const Color(0xffe2b795) : const Color(0xff5c3623),
    onPrimary: dark ? const Color(0xff352115) : Colors.white,
    primaryContainer: dark ? const Color(0xff4a3022) : const Color(0xffefdfd2),
    onPrimaryContainer: dark ? const Color(0xffffe4ce) : const Color(0xff45291b),
  );
  return ThemeData(useMaterial3: true, colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xff302018) : const Color(0xff4b3023),
      foregroundColor: Colors.white,
    ),
  );
}
