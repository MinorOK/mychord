import 'package:material_ui/material_ui.dart';

import '../song.dart';

class ChartLine extends StatelessWidget {
  const ChartLine(this.line, this.shift, this.flats, this.size, {this.centered = false});
  final String line;
  final int shift;
  final bool flats;
  final double size;
  final bool centered;
  @override
  Widget build(BuildContext context) {
    if (line.isEmpty) return const SizedBox(height: 14);
    if (line.startsWith('{') && line.endsWith('}')) {
      final colors = Theme.of(context).colorScheme;
      return Padding(padding: const EdgeInsets.only(top: 8, bottom: 12), child: Align(
        alignment: centered ? Alignment.center : Alignment.centerLeft, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(8)),
          child: Text(line.substring(1, line.length - 1),
            style: TextStyle(color: colors.onPrimaryContainer, fontWeight: FontWeight.w700, fontSize: size * 0.9)),
        ),
      ));
    }
    final bars = parseBarredChordLine(line);
    if (bars != null) {
      final colors = Theme.of(context).colorScheme;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Wrap(
          alignment: centered ? WrapAlignment.center : WrapAlignment.start,
          spacing: 10,
          runSpacing: 7,
          children: [
            for (var index = 0; index < bars.length; index++)
              if (bars[index].isNotEmpty || index < bars.length - 1)
                Text.rich(
                  TextSpan(children: [
                    if (bars[index].isNotEmpty)
                      TextSpan(text: bars[index].map(
                        (chord) => transpose(chord, shift, flats: flats),
                      ).join('  ')),
                    if (index < bars.length - 1)
                      TextSpan(
                        text: bars[index].isEmpty ? '|' : '\u00a0\u00a0|',
                        style: TextStyle(color: colors.onSurfaceVariant, fontWeight: FontWeight.normal),
                      ),
                  ]),
                  style: TextStyle(color: colors.primary, fontSize: size, fontWeight: FontWeight.bold),
                ),
          ],
        ),
      );
    }
    final parts = parseLine(line);
    final hasChords = parts.any((p) => p.chord.isNotEmpty);
    final hasLyrics = parts.any((p) => p.lyric.trim().isNotEmpty);
    return Padding(padding: const EdgeInsets.only(bottom: 10), child: Wrap(
      alignment: centered ? WrapAlignment.center : WrapAlignment.start,
      runSpacing: 7,
      children: [
        for (final part in parts)
          Padding(padding: EdgeInsets.only(right: hasLyrics ? 1 : 18), child: Column(
            mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasChords) Text(part.chord.isEmpty ? ' ' : transpose(part.chord, shift, flats: flats),
                style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: size, fontWeight: FontWeight.bold)),
              if (hasLyrics) Text(part.lyric, style: TextStyle(fontSize: size, height: 1.5)),
            ],
          )),
      ],
    ));
  }
}
