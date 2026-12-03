import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DisplaySettings extends ChangeNotifier {
  static const minSize = 14;
  static const maxSize = 32;
  static const maxColumns = 4;
  static const minScrollSpeed = 1;
  static const maxScrollSpeed = 8;
  DisplaySettings([this._store]) {
    _darkMode = ValueNotifier(_store?.getBool('mychord.dark') ?? false);
    _centerChart = _store?.getBool('mychord.centerChart') ?? false;
    _columns = (_store?.getInt('mychord.columns') ?? 1).clamp(1, maxColumns).toInt();
    _size = (_store?.getInt('mychord.size') ?? 19).clamp(minSize, maxSize).toInt();
    _scrollSpeed = (_store?.getInt('mychord.scrollSpeed') ?? 3)
        .clamp(minScrollSpeed, maxScrollSpeed).toInt();
  }

  final SharedPreferences? _store;
  late final ValueNotifier<bool> _darkMode;
  late bool _centerChart;
  late int _columns, _size, _scrollSpeed;

  ValueListenable<bool> get darkMode => _darkMode;
  bool get dark => _darkMode.value;
  bool get centerChart => _centerChart;
  int get columns => _columns;
  int get size => _size;
  int get scrollSpeed => _scrollSpeed;
  int get chartColumns => centerChart ? 1 : columns;

  void setDark(bool value) {
    if (value == dark) return;
    _darkMode.value = value;
    notifyListeners();
    _store?.setBool('mychord.dark', value);
  }

  void setColumns(int value) {
    final next = value.clamp(1, maxColumns).toInt();
    if (next == columns) return;
    _columns = next;
    notifyListeners();
    _store?.setInt('mychord.columns', next);
  }

  void setCenterChart(bool value) {
    if (value == centerChart) return;
    _centerChart = value;
    notifyListeners();
    _store?.setBool('mychord.centerChart', value);
  }

  void setSize(int value) {
    final next = value.clamp(minSize, maxSize).toInt();
    if (next == size) return;
    _size = next;
    notifyListeners();
    _store?.setInt('mychord.size', next);
  }

  void setScrollSpeed(int value) {
    final next = value.clamp(minScrollSpeed, maxScrollSpeed).toInt();
    if (next == scrollSpeed) return;
    _scrollSpeed = next;
    notifyListeners();
    _store?.setInt('mychord.scrollSpeed', next);
  }

  @override
  void dispose() {
    _darkMode.dispose();
    super.dispose();
  }
}
