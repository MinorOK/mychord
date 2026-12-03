class Song {
  const Song(this.id, this.title, this.artist, this.key, this.chart, this.revision);

  final String id, title, artist, key, chart;
  final int revision;

  factory Song.fromJson(Map<String, dynamic> row) => Song(
    row['id'] as String, row['title'] as String, row['artist'] as String,
    row['original_key'] as String, row['chart'] as String, row['revision'] as int,
  );
}

const sampleSongs = [
  Song('morning', 'เช้าวันซ้อม', 'แบบฝึกกีตาร์', 'C',
    '{Intro}\n[C]    [Am7]    [Fmaj7]    [G]\n\n{Verse}\n'
    '[C]แสงเช้า [G/B]ริมหน้าต่าง\n[Am7]ลองวางนิ้ว [F]ให้ตรงจังหวะ\n'
    '[Dm7]เสียงสาย [G7]ค่อยดังขึ้น[C]มา\n\n{Outro}\n[F]    [G]    [C]', 1),
  Song('evening', 'Evening Walk', 'แบบฝึกกีตาร์', 'Em',
    '{Fingerstyle}\n[Em]    [Cmaj7]    [G]    [D/F#]\n\n'
    '{Turnaround}\n[Am7]    [B7]    [Em]', 1),
];

const _sharps = ['C','C#','D','D#','E','F','F#','G','G#','A','A#','B'];
const _flats = ['C','Db','D','Eb','E','F','Gb','G','Ab','A','Bb','B'];
const _natural = {'C':0, 'D':2, 'E':4, 'F':5, 'G':7, 'A':9, 'B':11};
final _chord = RegExp(r'^([A-G][#b♯♭]?)((?:[^/\s\[\]]|/[0-9])*?)(?:/([A-G][#b♯♭]?))?$');
final chordMarkers = RegExp(r'\[([^\[\]]+)\]');
final keyPattern = RegExp(r'^[A-G][#b]?m?$');

bool useFlats(String key, int shift) {
  if (shift % 12 == 0) return key.contains('b');
  final minor = key.endsWith('m');
  final pitch = (_pitch(key.replaceAll('m', '')) + shift) % 12;
  return (minor ? {0,2,3,5,7,10} : {1,3,5,8,10}).contains(pitch);
}

int _pitch(String note) {
  final modifier = note.substring(1);
  final accidental = switch (modifier) {
    '#' || '♯' => 1,
    'b' || '♭' => -1,
    _ => 0,
  };
  return _natural[note[0]]! + accidental;
}

String transpose(String chord, int shift, {bool flats = false}) {
  if (shift % 12 == 0) return chord;
  final match = _chord.firstMatch(chord);
  if (match == null) return chord;
  final notes = flats ? _flats : _sharps;
  String move(String note) => notes[(_pitch(note) + shift) % 12];
  final bass = match[3];
  return move(match[1]!) + match[2]! + (bass == null ? '' : '/' + move(bass));
}

class ChartPart {
  const ChartPart(this.chord, this.lyric);
  final String chord, lyric;
}

/// Read down each column before moving right. Prefer a nearby section start.
List<List<String>> splitChartColumns(List<String> lines, int count) {
  final result = <List<String>>[];
  var start = 0;
  bool heading(String line) => line.startsWith('{') && line.endsWith('}');
  for (var remaining = count; remaining > 1 && start < lines.length; remaining--) {
    final target = start + ((lines.length - start) / remaining).ceil();
    var cut = target;
    var distance = lines.length;
    final tolerance = ((target - start) / 2).ceil();
    for (var i = start + 1; i < lines.length; i++) {
      final delta = (target - i).abs();
      if (heading(lines[i]) && delta <= tolerance && delta < distance &&
          lines.length - i >= remaining - 1) {
        cut = i;
        distance = delta;
      }
    }
    if (cut < lines.length && heading(lines[cut - 1])) {
      cut = cut - 1 > start ? cut - 1 : cut + 1;
    }
    result.add(lines.sublist(start, cut));
    start = cut;
  }
  if (start < lines.length) result.add(lines.sublist(start));
  return result;
}

List<List<String>>? parseBarredChordLine(String line) {
  if (!line.contains('|') || !chordMarkers.hasMatch(line)) return null;
  if (line.replaceAll(chordMarkers, '').replaceAll('|', '').trim().isNotEmpty) return null;
  return [
    for (final bar in line.split('|'))
      [for (final chord in chordMarkers.allMatches(bar)) chord[1]!],
  ];
}

List<ChartPart> parseLine(String line) {
  final markers = chordMarkers.allMatches(line).toList();
  if (markers.isEmpty) return [ChartPart('', line)];
  return [
    if (markers.first.start > 0) ChartPart('', line.substring(0, markers.first.start)),
    for (var i = 0; i < markers.length; i++)
      ChartPart(markers[i][1]!, line.substring(markers[i].end,
        i + 1 < markers.length ? markers[i + 1].start : line.length)),
  ];
}
