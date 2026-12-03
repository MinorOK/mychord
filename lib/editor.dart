import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import 'catalog.dart';
import 'song.dart';

class SongEditor extends StatefulWidget {
  const SongEditor(this.catalog, this.song, {super.key});
  final Catalog catalog;
  final Song? song;
  @override
  State<SongEditor> createState() => _SongEditorState();
}

class _SongEditorState extends State<SongEditor> {
  final form = GlobalKey<FormState>();
  late final songId = widget.song?.id ?? const Uuid().v4();
  late final title = TextEditingController(text: widget.song?.title);
  late final artist = TextEditingController(text: widget.song?.artist);
  late final songKey = TextEditingController(text: widget.song?.key ?? 'C');
  late final chart = TextEditingController(text: widget.song?.chart);
  final chartFocus = FocusNode();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    for (final c in [title, artist, songKey, chart]) { c.dispose(); }
    chartFocus.dispose();
    super.dispose();
  }

  void insertSection(String name) {
    final text = chart.text;
    final caret = chart.selection.isValid ? chart.selection.start : text.length;
    // Keep a chord/lyric line intact when the cursor is in the middle of it.
    final endOfLine = text.indexOf('\n', caret);
    final atLineStart = caret == 0 || text[caret - 1] == '\n';
    final offset = atLineStart ? caret : (endOfLine == -1 ? text.length : endOfLine);
    final prefix = offset > 0 && text[offset - 1] != '\n' ? '\n' : '';
    final heading = '$prefix{$name}\n';
    final suffix = offset < text.length && text[offset] != '\n' ? '\n' : '';
    final next = text.replaceRange(offset, offset, heading + suffix);
    if (next.length > 50000) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('เพิ่มท่อนไม่ได้ เพราะเกิน 50,000 ตัวอักษร')));
      return;
    }
    chart.value = TextEditingValue(text: next, selection: TextSelection.collapsed(offset: offset + heading.length));
    chartFocus.requestFocus();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() { busy = true; error = null; });
    try {
      final song = await widget.catalog.save(songId, widget.song, title.text.trim(), artist.text.trim(), songKey.text.trim(), chart.text.trim());
      if (mounted) Navigator.pop(context, song);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = e is SaveConflict ? 'เพลงนี้มีการแก้ไขแล้ว หรือสิทธิ์ของคุณเปลี่ยนไป คัดลอกงานไว้ก่อน แล้วเปิดเพลงใหม่'
            : 'บันทึกไม่สำเร็จ กรุณาตรวจการเชื่อมต่อและสิทธิ์แก้ไข';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget field(String label, TextEditingController c, int max, {bool isChart = false, bool isKey = false}) =>
      Padding(padding: const EdgeInsets.only(bottom: 16), child: TextFormField(
        controller: c, focusNode: isChart ? chartFocus : null, readOnly: busy, maxLength: max, minLines: isChart ? 8 : 1, maxLines: isChart ? null : 1,
        decoration: InputDecoration(labelText: label, alignLabelWithHint: true, border: const OutlineInputBorder()),
        validator: (value) {
          final v = value?.trim() ?? '';
          if (v.isEmpty) return 'กรุณากรอก' + label;
          if (isKey && !keyPattern.hasMatch(v)) return 'ตัวอย่างคีย์ C, Bb, F#m';
          return null;
        },
      ));
    return Scaffold(appBar: AppBar(title: Text(widget.song == null ? 'เพิ่มเพลง' : 'แก้ไขเพลง')),
      body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720),
        child: Form(key: form, child: ListView(padding: const EdgeInsets.all(24), children: [
          field('ชื่อเพลง', title, 160), field('ศิลปิน', artist, 160), field('คีย์ต้นฉบับ', songKey, 3, isKey: true),
          Align(alignment: Alignment.centerLeft, child: PopupMenuButton<String>(
            enabled: !busy, tooltip: 'เพิ่มท่อนเพลง', onSelected: insertSection,
            itemBuilder: (_) => [
              for (final name in const ['Intro', 'Verse 1', 'Pre-Chorus', 'Chorus', 'Verse 2', 'Instrumental', 'Bridge', 'Outro'])
                PopupMenuItem(value: name, child: Text(name)),
            ],
            child: const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Row(
              mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.add), SizedBox(width: 6), Text('เพิ่มท่อนเพลง'), Icon(Icons.arrow_drop_down),
              ],
            )),
          )),
          const Text('ท่อนดนตรีใส่คอร์ดล้วน เช่น [C] [Am7] [F] [G] ส่วนท่อนร้องให้วางคอร์ดหน้าคำ เช่น [C]แสงเช้า [G/B]ริมหน้าต่าง เปลี่ยนชื่อท่อนได้ใน { }'),
          const SizedBox(height: 12), field('คอร์ดและเนื้อร้อง', chart, 50000, isChart: true),
          if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          FilledButton.icon(onPressed: busy ? null : save, icon: const Icon(Icons.check), label: Text(busy ? 'กำลังบันทึก…' : 'บันทึกเพลง')),
        ])),
      )),
    );
  }
}
