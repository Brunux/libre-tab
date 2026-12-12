import 'package:flutter_test/flutter_test.dart';
import 'package:libre_tab/core/chordpro/chord_sheet_importer.dart';
import 'package:libre_tab/core/chordpro/chordpro_parser.dart';
import 'package:libre_tab/core/chordpro/song.dart';

// Original examples based on spacing and annotations in pasted sheets.
List<SectionBlock> sections(String paste) => ChordProParser.parse(
  ChordSheetImporter.convert(paste).chordPro,
).blocks.cast<SectionBlock>();

void main() {
  test('a note on the fourth string does not split the tab', () {
    const rows = [
      'e|--2--|-----|',
      'B|--3--|-----|',
      'G|--2--|-----|',
      'D|--0--|-----| *drums only',
      'A|-----|-----|',
      'E|-----|-----|',
    ];
    final blocks = sections(
      [
        '[Verse]',
        ' ',
        ...rows,
        '  Yö vaihtuu',
        '',
        '[Chorus]',
        ' ',
        'D',
        'Hei',
      ].join('\r\n'),
    );
    expect(blocks.map((b) => (b.kind, b.label)), [
      (SectionKind.tab, 'Verse'),
      (SectionKind.none, null),
      (SectionKind.chorus, null),
    ]);
    expect(blocks.first.lines.cast<TabLine>().map((l) => l.text), rows);
    final lyric = blocks[1].lines.single as LyricLine;
    expect(lyric.segments.single.lyric, '  Yö vaihtuu');
    final chorus = blocks.last.lines.single as LyricLine;
    expect(chorus.segments.single.chord, 'D');
    expect(chorus.segments.single.lyric, 'Hei');
  });

  test('alternate tunings and separate runs of tab keep their own labels', () {
    final blocks = sections('''
Intro:

Eb|--0h2--| (x2)
Bb|--3----|

Gb|---4---|
[Coro x2]

F#|--2--|\tdejar sonar
C#|--0--|''');
    expect(blocks.map((b) => b.label), ['Intro', null, 'Coro x2']);
    expect(blocks.map((b) => b.lines.length), [2, 1, 2]);
    expect(blocks.map((b) => b.kind), everyElement(SectionKind.tab));
  });

  test('a tab after lyrics does not take the verse label', () {
    final blocks = sections('Estrofa 2:\n\nLuna azul\ne♭|--0--|\nF♯|--2--|');
    expect(blocks.map((b) => (b.kind, b.label)), [
      (SectionKind.verse, 'Estrofa 2'),
      (SectionKind.tab, null),
    ]);
  });

  test('a dash in prose or a note without a closing bar is not tab', () {
    for (final line in ['A|0| pre-chorus', 'E|--0-- words', 'D|--2--|words']) {
      final block = sections('[Verse]\n\n$line').single;
      expect(block.kind, SectionKind.verse, reason: line);
      expect((block.lines.single as LyricLine).segments.single.lyric, line);
    }
  });
}
