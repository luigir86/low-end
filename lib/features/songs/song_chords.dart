import '../harmony/harmony.dart';

/// Which chords the page of a song proposes, read from the song itself:
/// triads, sevenths once most of its chords have one, or every chord a
/// dominant seventh, as in a blues.
enum ChordFamily {
  triads,
  sevenths,
  blues;

  static ChordFamily of(Giro giro) {
    final chords = [...giro.chords];
    final four = chords.where((c) => c.quality.semitones.length > 2);
    if (four.length * 2 <= chords.length) return triads;
    return four.every((c) => c.quality == ChordQuality.dominant)
        ? blues
        : sevenths;
  }
}

/// The chords proposed for a song, one on each of the twelve notes: first the
/// six of the key a song mostly uses (I ii iii IV V vi; in minor i ♭III iv V
/// ♭VI ♭VII), then the other six in the order of the notes. Any other kind
/// of chord on the same note is one touch more.
List<GiroChord> songChords({required bool minor, required ChordFamily family}) {
  ChordQuality one(ChordQuality triad, ChordQuality seventh) =>
      switch (family) {
        ChordFamily.triads => triad,
        ChordFamily.sevenths => seventh,
        ChordFamily.blues => ChordQuality.dominant,
      };
  final maj = one(ChordQuality.major, ChordQuality.major7);
  final min = one(ChordQuality.minor, ChordQuality.minor7);
  final dom = one(ChordQuality.major, ChordQuality.dominant);
  final dim = one(ChordQuality.diminished, ChordQuality.halfDiminished);
  return [
    for (final (degree, offset, quality)
        in minor
            ? [
                (0, 0, min),
                (2, 3, maj),
                (3, 5, min),
                (4, 7, dom),
                (5, 8, maj),
                (6, 10, dom),
                (1, 1, maj),
                (1, 2, dim),
                (2, 4, maj),
                (3, 6, dim),
                (5, 9, maj),
                (6, 11, dim),
              ]
            : [
                (0, 0, maj),
                (1, 2, min),
                (2, 4, min),
                (3, 5, maj),
                (4, 7, dom),
                (5, 9, min),
                (1, 1, maj),
                (2, 3, maj),
                (3, 6, dim),
                (5, 8, maj),
                (6, 10, dom),
                (6, 11, dim),
              ])
      GiroChord(degree, offset, quality),
  ];
}
