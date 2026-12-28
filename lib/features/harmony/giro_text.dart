import 'harmony.dart';

// A giro written in text and read back: "I | vi | IV V | I", one chord as
// its Roman numeral and what follows it on a lead sheet, in plain letters.
// It is how a song of the player's is kept, sent in a link and written by an
// assistant (docs/llm.md): readable, and the same in every key.

/// What follows the numeral of each kind of chord. Its small or capital
/// letters already say whether the third is minor, as in [GiroChord.numeral]
/// ("ii7" is a minor seventh, "V7" a dominant one).
const _suffixes = {
  ChordQuality.major: '',
  ChordQuality.minor: '',
  ChordQuality.dominant: '7',
  ChordQuality.minor7: '7',
  ChordQuality.dominantFlat9: '7b9',
  ChordQuality.major7: 'maj7',
  ChordQuality.halfDiminished: 'm7b5',
  ChordQuality.diminished: 'dim',
  ChordQuality.sus4: 'sus4',
};

/// Other ways the same chords are written, read but never written here: a
/// person or an assistant may use them, whatever the case of the numeral.
const _alsoRead = {
  'm': ChordQuality.minor,
  'm7': ChordQuality.minor7,
  'M7': ChordQuality.major7,
  'Δ': ChordQuality.major7,
  'Δ7': ChordQuality.major7,
  '7b5': ChordQuality.halfDiminished,
  'ø': ChordQuality.halfDiminished,
  'ø7': ChordQuality.halfDiminished,
  '°': ChordQuality.diminished,
  'o': ChordQuality.diminished,
  'sus': ChordQuality.sus4,
};

/// One chord as text: "ii7", "bVII", "Imaj7".
String chordToText(GiroChord chord) =>
    '${chord.numeral.replaceAll('♭', 'b').replaceAll('♯', '#')}'
    '${_suffixes[chord.quality]}';

/// [giro] as text, its bars parted by [bar] and the two chords of a bar by
/// [half]: "I | vi | IV V | I". That its key is minor is not in it.
String giroToText(Giro giro, {String bar = ' | ', String half = ' '}) => [
  for (final (i, chord) in giro.bars.indexed)
    [
      chordToText(chord),
      if (giro.secondHalf(i) case final second?) chordToText(second),
    ].join(half),
].join(bar);

final _chord = RegExp(
  r'^([b#]?)(VII|VI|V|IV|III|II|I|vii|vi|v|iv|iii|ii|i)(.*)$',
);

/// Whether the numeral of a chord is in small letters: its third is minor.
bool _smallNumeral(ChordQuality quality) => quality.semitones.contains(3);

/// Reads one chord written by [chordToText]; throws a [FormatException]
/// saying which chord cannot be read.
GiroChord chordFromText(String text) {
  final plain = text.trim().replaceAll('♭', 'b').replaceAll('♯', '#');
  final match = _chord.firstMatch(plain);
  if (match != null) {
    final (sign, numeral, suffix) = (match[1], match[2]!, match[3]);
    final small = numeral == numeral.toLowerCase();
    final quality =
        _suffixes.entries
            .where((e) => e.value == suffix && _smallNumeral(e.key) == small)
            .firstOrNull
            ?.key ??
        _alsoRead[suffix];
    if (quality != null) {
      final degree = GiroChord.numerals.indexOf(numeral.toUpperCase());
      final shift = switch (sign) {
        'b' => -1,
        '#' => 1,
        _ => 0,
      };
      return GiroChord(
        degree,
        (GiroChord.majorScale[degree] + shift + 12) % 12,
        quality,
      );
    }
  }
  throw FormatException('"$text" is not a chord such as I, ii7 or bVII.');
}

/// Reads what [giroToText] wrote, with either of its ways to part the bars
/// ("|" or "-") and the two chords of a bar (a space or a dot).
Giro giroFromText(String text, {bool minor = false}) {
  final bars = [
    for (final bar in text.trim().split(RegExp('[|-]')))
      [
        for (final chord in bar.trim().split(RegExp(r'[\s.]+')))
          if (chord.isNotEmpty) chordFromText(chord),
      ],
  ];
  // "| I | V |": the lines at the two ends are only drawn.
  if (bars.length > 1 && bars.first.isEmpty) bars.removeAt(0);
  if (bars.length > 1 && bars.last.isEmpty) bars.removeLast();
  if (bars.any((bar) => bar.isEmpty || bar.length > 2)) {
    throw FormatException('Every bar of "$text" needs one or two chords.');
  }
  return Giro(
    [for (final bar in bars) bar.first],
    secondHalves: [for (final bar in bars) bar.length == 2 ? bar.last : null],
    minor: minor,
  );
}
