import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'catalog.dart';
import 'display_settings.dart';
import 'library/library_page.dart';
import 'songbook_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  SupabaseClient? client;
  String? problem;
  if (url.isNotEmpty || key.isNotEmpty) {
    try {
      if (url.isEmpty || key.isEmpty) throw const FormatException();
      await Supabase.initialize(url: url, publishableKey: key);
      client = Supabase.instance.client;
    } catch (_) {
      problem = 'เปิด mychord ไม่สำเร็จ กรุณาตรวจค่า SUPABASE_URL และ SUPABASE_PUBLISHABLE_KEY แล้วโหลดหน้าใหม่';
    }
  }
  SharedPreferences? preferences;
  try {
    preferences = await SharedPreferences.getInstance();
  } catch (_) {
    // Reading settings remains available when the browser disables storage.
  }
  runApp(MyChord(Catalog(client), startupError: problem, preferences: preferences));
}

class MyChord extends StatefulWidget {
  const MyChord(this.catalog, {super.key, this.startupError, this.preferences});
  final Catalog catalog;
  final String? startupError;
  final SharedPreferences? preferences;
  @override
  State<MyChord> createState() => _MyChordState();
}

class _MyChordState extends State<MyChord> {
  late final settings = DisplaySettings(widget.preferences);
  @override
  void dispose() {
    settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: settings.darkMode,
    builder: (context, dark, _) => MaterialApp(
      title: 'mychord',
      debugShowCheckedModeBanner: false,
      theme: songbookTheme(Brightness.light),
      darkTheme: songbookTheme(Brightness.dark),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: widget.startupError == null
          ? LibraryPage(widget.catalog, settings)
          : Scaffold(body: Center(child: Text(widget.startupError!))),
    ),
  );
}
