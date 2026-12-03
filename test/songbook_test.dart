import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mychord/catalog.dart';
import 'package:mychord/editor.dart';
import 'package:mychord/display_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mychord/main.dart';
import 'package:mychord/reader.dart';
import 'package:mychord/song.dart';

Future<void> revealInReader(WidgetTester tester, Finder target, double delta) async {
  final scrollable = find.descendant(
    of: find.byType(Reader),
    matching: find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
    ),
  );
  await tester.scrollUntilVisible(target, delta, scrollable: scrollable);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('splits instrumental bars without treating lyric pipes as bar lines', () {
    expect(parseBarredChordLine('[G] [F#m] | [F] [E] | [Eb] [E]'), [
      ['G', 'F#m'], ['F', 'E'], ['Eb', 'E'],
    ]);
    expect(parseBarredChordLine('[C]hello | [F]world'), isNull);
    expect(parseBarredChordLine('[C] [Fm]'), isNull);
  });
  test('column breaks retain lyrics and keep section headings with their lines', () {
    const lines = ['{Intro}', '[C]', '{Verse}', '[C]one', '[G]two', '{Outro}', '[C]'];
    final columns = splitChartColumns(lines, 3);
    expect(columns, [
      ['{Intro}', '[C]'],
      ['{Verse}', '[C]one', '[G]two'],
      ['{Outro}', '[C]'],
    ]);
    for (final n in [1, 2, 3]) {
      expect(splitChartColumns(lines, n).expand((c) => c), lines);
    }
    const fourSections = [...lines, '{Ending}', '[E]'];
    final fourColumns = splitChartColumns(fourSections, 4);
    expect(fourColumns, hasLength(4));
    expect(fourColumns.expand((column) => column), fourSections);
  });

  test('reader preferences restore together', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SharedPreferences.getInstance();
    final settings = DisplaySettings(store);
    settings.setDark(true);
    settings.setColumns(4);
    settings.setSize(26);
    settings.setScrollSpeed(6);
    settings.setCenterChart(true);
    final restored = DisplaySettings(store);
    expect(restored.dark, isTrue);
    expect(restored.columns, 4);
    expect(restored.size, 26);
    expect(restored.scrollSpeed, 6);
    expect(restored.chartColumns, 1);
    settings.dispose();
    restored.dispose();
  });
  test('moves chord roots and bass without changing the chord quality', () {
    expect(transpose('G/B', -3), 'E/G#');
    expect(transpose('Am7', -3), 'F#m7');
    expect(transpose('B♭maj7/D', 2), 'Cmaj7/E');
    expect(transpose('E7(b9)', 1), 'F7(b9)');
    expect(transpose('C6/9/E', -3), 'A6/9/C#');
    expect(transpose('Ab/C', 0), 'Ab/C');
    expect(transpose('N.C.', -3), 'N.C.');
    expect(transpose('C', -2, flats: useFlats('C', -2)), 'Bb');
  });

  test('keeps leading lyrics, empty chords and multilingual text aligned', () {
    final parts = parseLine('ก่อน[C]あさ[G/B][Am] เช้านี้');
    expect(parts.map((p) => p.chord), ['', 'C', 'G/B', 'Am']);
    expect(parts.map((p) => p.lyric), ['ก่อน', 'あさ', '', ' เช้านี้']);
  });

  testWidgets('inserts a repeated section without splitting existing lyrics', (tester) async {
    const original = Song('test', 'Practice', 'Guitar', 'C', '{Chorus}\n[C]hello\n[G]world', 1);
    await tester.pumpWidget(const MaterialApp(home: SongEditor(Catalog(null), original)));
    final chartField = find.widgetWithText(TextFormField, 'คอร์ดและเนื้อร้อง');
    final controller = tester.widget<TextFormField>(chartField).controller!;
    controller.selection = const TextSelection.collapsed(offset: 12);
    final add = find.text('เพิ่มท่อนเพลง');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chorus'));
    await tester.pumpAndSettle();
    expect(controller.text, '{Chorus}\n[C]hello\n{Chorus}\n\n[G]world');
    expect(controller.selection.start, controller.text.indexOf('\n[G]world'));
  });

  testWidgets('compact library opens a song, transposes three steps, then resets', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyChord(Catalog(null)));
    await tester.pumpAndSettle();
    expect(find.text('mychord'), findsOneWidget);
    expect(find.byTooltip('เพิ่มเพลง'), findsNothing);
    await tester.tap(find.text('เช้าวันซ้อม'));
    await tester.pumpAndSettle();
    for (int i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('ลดครึ่งเสียง'));
      await tester.pump();
    }
    expect(find.text('คีย์ A'), findsOneWidget);
    await revealInReader(tester, find.text('E/G#'), 200);
    expect(find.text('E/G#'), findsOneWidget);
    await revealInReader(tester, find.text('คีย์เดิม · C'), -200);
    await tester.tap(find.text('คีย์เดิม · C'));
    await tester.pump();
    expect(find.text('คีย์ C'), findsOneWidget);
    await tester.tap(find.byTooltip('กลับหน้าแรก'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'evening');
    await tester.pumpAndSettle();
    expect(find.text('Evening Walk · แบบฝึกกีตาร์'), findsOneWidget);
    expect(find.text('เช้าวันซ้อม'), findsOneWidget);
  });

  testWidgets('universal search opens an artist page and its songs', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1024, 768));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyChord(_TestCatalog()));
    await tester.pumpAndSettle();
    expect(find.text('เพลงทั้งหมด'), findsOneWidget);
    expect(find.text('Evening Walk'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'BackNumber');
    await tester.pumpAndSettle();
    expect(find.text('Evening Walk'), findsOneWidget);
    expect(find.text('เพลงทั้งหมด'), findsOneWidget);
    await tester.tap(find.text('Back Number · ศิลปิน'));
    await tester.pumpAndSettle();
    expect(find.text('Christmas Song'), findsOneWidget);
    expect(find.text('Hikarino Machi'), findsOneWidget);
    expect(find.text('Evening Walk'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);

    await tester.tap(find.text('Christmas Song'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(Reader)).width, 1024);
    expect(find.text('คีย์ E'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'hikarinomachi');
    await tester.pumpAndSettle();
    expect(find.byType(Reader), findsOneWidget);
    expect(find.text('คีย์ E'), findsOneWidget);
    expect(find.text('Hikarino Machi · back  number'), findsOneWidget);
    expect(find.byTooltip('ย้อนกลับ'), findsNothing);
    await tester.tap(find.byTooltip('กลับหน้าแรก'));
    await tester.pumpAndSettle();
    expect(find.text('เพลงทั้งหมด'), findsOneWidget);
    expect(find.text('Evening Walk'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'BackNumber');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('กลับหน้าแรก'));
    await tester.pumpAndSettle();
    expect(find.text('เพลงทั้งหมด'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
  });

  testWidgets('auto scroll runs at the selected speed, pauses and stops at the end', (tester) async {
    final settings = DisplaySettings()..setColumns(2);
    addTearDown(settings.dispose);
    final song = Song('long', 'Practice', 'Guitar', 'C',
        List.filled(40, '[C]hello').join('\n'), 1);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Reader(song: song, settings: settings),
    ))));
    final controller = tester.widget<ListView>(find.byType(ListView)).controller!;
    Future<void> advance() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    final play = find.byTooltip('เลื่อนอัตโนมัติ');
    expect(tester.getCenter(play).dx, greaterThan(700));
    await tester.tap(play);
    await tester.pump();
    await advance();
    final slow = controller.offset;
    expect(slow, greaterThan(0));
    await tester.tap(find.byTooltip('เพิ่มความเร็วเลื่อน'));
    await advance();
    expect(controller.offset - slow, greaterThan(slow));
    await tester.tap(find.byTooltip('ลดความเร็วเลื่อน'));
    await tester.pump();
    expect(find.bySemanticsLabel('ความเร็ว 3'), findsOneWidget);
    await tester.tap(find.byTooltip('พักเลื่อนอัตโนมัติ'));
    final paused = controller.offset;
    await advance();
    expect(controller.offset, paused);

    await tester.tap(play);
    await tester.pump();
    controller.jumpTo(controller.position.maxScrollExtent);
    await advance();
    expect(play, findsOneWidget);
  });

  testWidgets('reader controls update the chart directly on a phone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyChord(Catalog(null)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('เช้าวันซ้อม'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('เปลี่ยนเป็นโหมดมืด'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
    await tester.tap(find.byTooltip('เปลี่ยนเป็นโหมดสว่าง'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.light);

    for (final action in [('A+', 20.0), ('A−', 19.0)]) {
      await revealInReader(tester, find.text(action.$1), -200);
      await tester.tap(find.text(action.$1));
      await tester.pumpAndSettle();
      for (final text in ['Fmaj7', 'ริมหน้าต่าง']) {
        final label = find.text(text);
        await revealInReader(tester, label, 200);
        expect(tester.widget<Text>(label).style?.fontSize, action.$2);
      }
    }

    final columnPicker = find.byType(SegmentedButton<int>);
    for (final count in [2, 3, 1, 4]) {
      final option = find.descendant(of: columnPicker, matching: find.text('$count'));
      await revealInReader(tester, option, -200);
      await tester.tap(option);
      await tester.pumpAndSettle();
      final control = tester.widget<SegmentedButton<int>>(columnPicker);
      expect(control.selected, {count});
      await revealInReader(tester, find.text('Intro'), 200);
      final chartScroll = find.byWidgetPredicate((widget) =>
          widget is SingleChildScrollView && widget.scrollDirection == Axis.horizontal);
      expect(chartScroll, count == 1 ? findsNothing : findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await revealInReader(tester, find.text('กึ่งกลาง'), -200);
    await tester.tap(find.text('กึ่งกลาง'));
    await tester.pumpAndSettle();
    final centered = tester.widget<SegmentedButton<int>>(columnPicker);
    expect(centered.selected, {1});
    expect(centered.onSelectionChanged, isNull);
    await revealInReader(tester, find.text('Intro'), 200);
    expect(tester.getCenter(find.text('Intro')).dx, closeTo(195, 1));
    await revealInReader(tester, find.text('ชิดซ้าย'), -200);
    await tester.tap(find.text('ชิดซ้าย'));
    await tester.pumpAndSettle();
    expect(tester.widget<SegmentedButton<int>>(columnPicker).selected, {4});
  });
}

class _TestCatalog extends Catalog {
  const _TestCatalog() : super(null);

  @override
  Future<List<Song>> songs() async => const [
    ...sampleSongs,
    Song('christmas', 'Christmas Song', 'Back Number', 'E', '{Intro}\n[E]', 1),
    Song('hikari', 'Hikarino Machi', 'back  number', 'A', '{Intro}\n[A]', 1),
  ];
}
