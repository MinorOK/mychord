import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'display_settings.dart';
import 'reader/chart_line.dart';
import 'reader/reader_controls.dart';
import 'song.dart';

class Reader extends StatefulWidget {
  const Reader({super.key, required this.song, required this.settings, this.onEdit, this.onArtist});
  final Song song;
  final DisplaySettings settings;
  final VoidCallback? onEdit;
  final VoidCallback? onArtist;
  @override
  State<Reader> createState() => _ReaderState();
}

class _ReaderState extends State<Reader> with SingleTickerProviderStateMixin {
  final scroll = ScrollController();
  late final ticker = createTicker(_scrollFrame);
  Duration? lastFrame;
  int shift = 0;

  void _scrollFrame(Duration elapsed) {
    final previous = lastFrame;
    lastFrame = elapsed;
    if (!scroll.hasClients || previous == null) return;

    final position = scroll.position;
    if (position.pixels >= position.maxScrollExtent) {
      _pauseScroll();
      return;
    }
    final seconds = math.min((elapsed - previous).inMicroseconds / 1000000, 0.05);
    final distance = seconds * widget.settings.scrollSpeed * 9;
    scroll.jumpTo(math.min(position.pixels + distance, position.maxScrollExtent));
  }

  void _pauseScroll() {
    if (!ticker.isActive) return;
    setState(() {
      ticker.stop();
      lastFrame = null;
    });
  }

  void _toggleScroll() {
    if (ticker.isActive) {
      _pauseScroll();
    } else {
      setState(() {
        ticker.start();
      });
    }
  }

  @override
  void dispose() {
    ticker.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.settings,
    builder: (context, _) => _buildReader(context),
  );

  Widget _buildReader(BuildContext context) {
    final song = widget.song;
    final colors = Theme.of(context).colorScheme;
    final settings = widget.settings;
    final count = settings.chartColumns;
    final center = settings.centerChart;
    final size = settings.size.toDouble();
    final lines = song.chart.split('\n').map((line) => line.trimRight()).toList();
    final flats = useFlats(song.key, shift);
    final currentKey = transpose(song.key, shift, flats: flats);
    final signed = shift > 0 ? '+$shift' : '$shift';
    final leftInset = MediaQuery.sizeOf(context).width < 600 ? 16.0 : 36.0;
    const rightInset = 64.0;
    final chart = ListView(
      controller: scroll,
      key: PageStorageKey(song.id),
      padding: EdgeInsets.fromLTRB(leftInset, 24, rightInset, 32),
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(song.title, style: TextStyle(fontFamily: 'serif', fontWeight: FontWeight.bold, fontSize: 36, color: colors.onSurface)),
            if (widget.onArtist == null)
              Text(song.artist, style: const TextStyle(fontSize: 16))
            else
              TextButton(
                onPressed: () { _pauseScroll(); widget.onArtist!(); },
                style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                child: Text(song.artist),
              ),
          ])),
          if (widget.onEdit != null) IconButton(
            onPressed: () { _pauseScroll(); widget.onEdit!(); },
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'แก้ไขเพลง',
          ),
        ]),
        const SizedBox(height: 22),
        Wrap(spacing: 18, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('คีย์ $currentKey', style: TextStyle(fontSize: 20, color: colors.primary, fontWeight: FontWeight.w700)),
          Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton.outlined(tooltip: 'ลดครึ่งเสียง', onPressed: shift <= -12 ? null : () => setState(() => shift--), icon: const Icon(Icons.remove)),
            SizedBox(width: 42, child: Text(signed, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
            IconButton.outlined(tooltip: 'เพิ่มครึ่งเสียง', onPressed: shift >= 12 ? null : () => setState(() => shift++), icon: const Icon(Icons.add)),
          ]),
          TextButton(onPressed: shift == 0 ? null : () => setState(() => shift = 0), child: Text('คีย์เดิม · ' + song.key)),
        ]),
        const SizedBox(height: 12),
        ReaderControls(settings),
        Divider(height: 32, color: colors.outlineVariant),
        if (count == 1)
          for (final line in lines)
            Padding(
              padding: EdgeInsets.only(left: center ? rightInset - leftInset : 0),
              child: ChartLine(line, shift, flats, size, centered: center),
            )
        else
          LayoutBuilder(builder: (context, constraints) {
            const gap = 20.0;
            final columns = splitChartColumns(lines, count);
            final width = math.max(constraints.maxWidth, count * size * 11 + gap * (count - 1));
            final columnWidth = (width - gap * (count - 1)) / count;
            return SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: width,
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (var i = 0; i < columns.length; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  SizedBox(width: columnWidth, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [for (final line in columns[i]) ChartLine(line, shift, flats, size)])),
                ],
              ]),
            ));
          }),
        const SizedBox(height: 32),
      ],
    );
    final speed = settings.scrollSpeed;
    final playing = ticker.isActive;
    return ColoredBox(
      color: colors.surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NotificationListener<ScrollStartNotification>(
            onNotification: (notification) {
              if (notification.depth == 0 && notification.dragDetails != null) {
                _pauseScroll();
              }
              return false;
            },
            child: chart,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 10),
              child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, children: [
                FloatingActionButton.small(
                  heroTag: null,
                  onPressed: _toggleScroll,
                  tooltip: playing ? 'พักเลื่อนอัตโนมัติ' : 'เลื่อนอัตโนมัติ',
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                  child: Icon(playing ? Icons.pause : Icons.play_arrow),
                ),
                const SizedBox(height: 8),
                Material(
                  color: colors.surfaceContainerLow,
                  elevation: 3,
                  shape: const StadiumBorder(),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      tooltip: 'เพิ่มความเร็วเลื่อน',
                      onPressed: speed < DisplaySettings.maxScrollSpeed
                          ? () => settings.setScrollSpeed(speed + 1) : null,
                      icon: const Icon(Icons.add),
                    ),
                    Semantics(label: 'ความเร็ว $speed', excludeSemantics: true,
                      child: Text('$speed', style: const TextStyle(fontWeight: FontWeight.bold))),
                    IconButton(
                      tooltip: 'ลดความเร็วเลื่อน',
                      onPressed: speed > DisplaySettings.minScrollSpeed
                          ? () => settings.setScrollSpeed(speed - 1) : null,
                      icon: const Icon(Icons.remove),
                    ),
                  ]),
                ),
              ])),
            ),
          ),
        ],
      ),
    );
  }
}
