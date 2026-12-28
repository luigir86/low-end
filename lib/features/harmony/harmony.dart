/// Chords and progressions for the harmony, in pure (just) intervals so the
/// notes do not beat against each other, which is what you want when
/// checking intonation.
library;

import 'package:flutter/foundation.dart';

import '../metronome/subdivision.dart';
import '../metronome/time_signature.dart';
import 'harmony_controller.dart';

/// The kind of a chord: its notes above the root as pure ratios, as
/// semitones, and as steps up the scale (2 for a third, 3 for a fourth, 6
/// for a seventh), which say what letter each note is written with.
enum ChordQuality {
  /// Major triad.
  major([1, 5 / 4, 3 / 2], [4, 7], [2, 4]),

  /// Minor triad.
  minor([1, 6 / 5, 3 / 2], [3, 7], [2, 4]),

  /// Dominant seventh, 7. The seventh is 16/9 (996 cents), the pure ratio
  /// closest to the minor seventh a bassist plays: the harmonic seventh,
  /// 7/4, would sound 31 cents flat of it.
  dominant([1, 5 / 4, 3 / 2, 16 / 9], [4, 7, 10], [2, 4, 6]),

  /// Dominant seventh with a flat ninth, 7♭9: the V of a minor key, from
  /// the harmonic minor. In C minor, G7♭9 is G B D F A♭: the major third is
  /// the leading tone to C, the ♭9 is the key's A♭. The ninth is 32/15, an
  /// octave above the pure half step 16/15.
  dominantFlat9([1, 5 / 4, 3 / 2, 16 / 9, 32 / 15], [4, 7, 10, 13], [
    2,
    4,
    6,
    8,
  ]),

  /// Major seventh, maj7 (15/8).
  major7([1, 5 / 4, 3 / 2, 15 / 8], [4, 7, 11], [2, 4, 6]),

  /// Minor seventh, m7 (9/5).
  minor7([1, 6 / 5, 3 / 2, 9 / 5], [3, 7, 10], [2, 4, 6]),

  /// Half-diminished seventh, m7♭5.
  halfDiminished([1, 6 / 5, 64 / 45, 16 / 9], [3, 6, 10], [2, 4, 6]),

  /// Diminished triad.
  diminished([1, 6 / 5, 64 / 45], [3, 6], [2, 4]),

  /// Suspended fourth, sus4: the fourth in place of the third.
  sus4([1, 4 / 3, 3 / 2], [5, 7], [3, 4]);

  const ChordQuality(this._ratios, this._semitones, this.letterSteps);

  final List<double> _ratios;
  final List<int> _semitones;

  /// How many letters above the root's each note above it is written.
  final List<int> letterSteps;

  /// Ratios to the root, the root first.
  List<double> get ratios => _ratios;

  /// The notes above the root, in semitones.
  List<int> get semitones => _semitones;

  /// The notes above the root as intervals, the way chord formulas write
  /// them: 3 and ♭3, 5 and ♭5, 7 and ♭7, ♭9, 4. The number is the letter
  /// step; the sign, how far the note is from the major scale of the root.
  List<String> get intervals => [
    for (final (i, steps) in letterSteps.indexed)
      _intervalName(steps, _semitones[i]),
  ];

  static String _intervalName(int steps, int semitones) {
    // The major scale of the root, by letter step: 2nds to 9ths.
    const major = {1: 2, 2: 4, 3: 5, 4: 7, 5: 9, 6: 11, 8: 14};
    final sign = switch (semitones - major[steps]!) {
      -2 => '𝄫',
      -1 => '♭',
      1 => '♯',
      _ => '',
    };
    return '$sign${steps + 1}';
  }
}

/// One chord of a progression: its root, in semitones above the key, its
/// quality and its Roman numeral. The numeral is written as musicians write
/// it: in small letters for a chord with a minor third (minor, m7, m7♭5,
/// diminished: i, iv, ii, vii), in capitals for major and dominant ones (I,
/// IV, V, ♭VI), so i–iv–♭VI–V reads as a minor blues before the chords sound.
/// Not "Im": the minor sign of the dial is "−".
class ProgressionStep {
  const ProgressionStep(this.offset, this.quality, this.numeral);

  final int offset;
  final ChordQuality quality;
  final String numeral;

  /// Steps up the scale from the key, 0 for I, 4 for V: which letter the
  /// root is written with. A ♭ or a ♯ before the numeral and its case do not count.
  int get degree => const [
    'I',
    'II',
    'III',
    'IV',
    'V',
    'VI',
    'VII',
  ].indexOf(numeral.replaceAll(RegExp('[♭♯]'), '').toUpperCase());
}

/// One bar of a [Giro]: its chord, as a step up the scale of the key
/// ([degree], 0 for I, 4 for V: the letter its root is written with), as
/// semitones above the key ([offset]), and its [quality]. Its Roman numeral
/// follows from them (see [numeral]), so a giro written by the player, not
/// only one of the [Progression]s, reads the same.
@immutable
class GiroChord {
  const GiroChord(this.degree, this.offset, this.quality);

  final int degree;
  final int offset;
  final ChordQuality quality;

  /// Semitones of the major scale above the key, by [degree].
  static const majorScale = [0, 2, 4, 5, 7, 9, 11];

  /// The numerals in capitals, by [degree].
  static const numerals = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII'];

  /// The Roman numeral, as [ProgressionStep] explains: a ♭ or a ♯ for a root
  /// off the major scale of the key (♭VII, ♭VI, as the minor keys are
  /// written), small letters for a chord with a minor third.
  String get numeral {
    final sign = switch ((offset - majorScale[degree] + 18) % 12 - 6) {
      -1 => '♭',
      1 => '♯',
      _ => '',
    };
    final minorThird = quality.semitones.contains(3);
    final roman = numerals[degree];
    return '$sign${minorThird ? roman.toLowerCase() : roman}';
  }

  @override
  bool operator ==(Object other) =>
      other is GiroChord &&
      other.degree == degree &&
      other.offset == offset &&
      other.quality == quality;

  @override
  int get hashCode => Object.hash(degree, offset, quality);

  @override
  String toString() => numeral;
}

/// A progression as Harmony plays it, one chord a bar or two (see
/// [secondHalves]), in a key not yet
/// chosen: one of the [Progression]s ([Progression.giro]), or one the player
/// wrote (Song in lib/features/songs). Everything Harmony shows and plays of a progression is
/// read from it, never from the menu's list.
@immutable
class Giro {
  Giro(
    Iterable<GiroChord> bars, {
    this.minor = false,
    Iterable<GiroChord?> secondHalves = const [],
  }) : bars = List.unmodifiable(bars),
       secondHalves = List.unmodifiable(_halves(secondHalves)) {
    if (this.bars.isEmpty) throw ArgumentError.value(bars, 'bars', 'empty');
    if (this.secondHalves.length > this.bars.length) {
      throw ArgumentError.value(secondHalves, 'secondHalves', 'too many');
    }
  }

  /// [secondHalves] without the bars of one chord at its end, so that a
  /// giro reads the same however many of them are written.
  static List<GiroChord?> _halves(Iterable<GiroChord?> secondHalves) {
    final halves = [...secondHalves];
    while (halves.isNotEmpty && halves.last == null) {
      halves.removeLast();
    }
    return halves;
  }

  /// The chord of each bar, the first bar first: in a bar with two chords,
  /// the first, which sounds from its "one".
  final List<GiroChord> bars;

  /// The chord each bar changes to halfway through (see
  /// TimeSignature.chordChange), the first bar first; null, or nothing,
  /// for a bar of one chord, as all of them are in the [Progression]s.
  final List<GiroChord?> secondHalves;

  /// The chord of the second half of [bar], or null when it holds one.
  GiroChord? secondHalf(int bar) =>
      bar < secondHalves.length ? secondHalves[bar] : null;

  /// The key is minor: its scale is the natural minor.
  final bool minor;

  int get length => bars.length;

  /// Every chord in the order it sounds: a bar's, then its second half's.
  Iterable<GiroChord> get chords sync* {
    for (final (bar, chord) in bars.indexed) {
      yield chord;
      final second = secondHalf(bar);
      if (second != null) yield second;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Giro &&
      other.minor == minor &&
      listEquals(other.bars, bars) &&
      listEquals(other.secondHalves, secondHalves);

  @override
  int get hashCode =>
      Object.hash(minor, Object.hashAll(bars), Object.hashAll(secondHalves));

  /// "I–VI–ii–V", a bar with two chords as "I VI".
  @override
  String toString() =>
      '${[for (final (i, c) in bars.indexed) secondHalf(i) == null ? '$c' : '$c ${secondHalf(i)}'].join('–')}'
      '${minor ? ' (minor)' : ''}';
}

/// Standard progressions, one chord per bar, played over and over in the
/// key of the note touched. Each lasts 4, 8 or 12 bars, as musical phrases
/// do: a loop of three bars would start again where the ear still expects
/// the I. Jazz ones, the blues and the minor circle of fifths are in
/// sevenths, the others in triads.
/// The menu lists them in this order: the giro di Do first, the one chosen
/// at the start, then from the easiest to the richest, in sections by
/// [ProgressionSection].
enum Progression {
  /// I–vi–IV–V, the "giro di Do" of Italian musicians and the doo-wop
  /// progression, as in Stand by Me: in C, C Am F G7.
  oneSixFourFive([
    ProgressionStep(0, ChordQuality.major, 'I'),
    ProgressionStep(9, ChordQuality.minor, 'vi'),
    ProgressionStep(5, ChordQuality.major, 'IV'),
    ProgressionStep(7, ChordQuality.dominant, 'V'),
  ]),

  /// I–V–vi–IV: in C, C G Am F.
  oneFiveSixFour([
    ProgressionStep(0, ChordQuality.major, 'I'),
    ProgressionStep(7, ChordQuality.major, 'V'),
    ProgressionStep(9, ChordQuality.minor, 'vi'),
    ProgressionStep(5, ChordQuality.major, 'IV'),
  ]),

  /// Pachelbel's Canon, eight bars: I–V–vi–iii–IV–I–IV–V, in D, D A Bm
  /// F♯m G D G A. Triads, as the Baroque wrote them; the progression pop
  /// has borrowed most.
  pachelbel([
    ProgressionStep(0, ChordQuality.major, 'I'),
    ProgressionStep(7, ChordQuality.major, 'V'),
    ProgressionStep(9, ChordQuality.minor, 'vi'),
    ProgressionStep(4, ChordQuality.minor, 'iii'),
    ProgressionStep(5, ChordQuality.major, 'IV'),
    ProgressionStep(0, ChordQuality.major, 'I'),
    ProgressionStep(5, ChordQuality.major, 'IV'),
    ProgressionStep(7, ChordQuality.major, 'V'),
  ]),

  /// Mixolydian, I–♭VII–IV–I: in D, D C G D, as in the verse of Sweet Child O' Mine.
  /// The ♭VII of a major key: the scale with a minor seventh.
  mixolydian([
    ProgressionStep(0, ChordQuality.major, 'I'),
    ProgressionStep(10, ChordQuality.major, '♭VII'),
    ProgressionStep(5, ChordQuality.major, 'IV'),
    ProgressionStep(0, ChordQuality.major, 'I'),
  ]),

  /// Andalusian cadence, in a minor key: in A, Am G F E.
  andalusian([
    ProgressionStep(0, ChordQuality.minor, 'i'),
    ProgressionStep(10, ChordQuality.major, '♭VII'),
    ProgressionStep(8, ChordQuality.major, '♭VI'),
    ProgressionStep(7, ChordQuality.major, 'V'),
  ], minor: true),

  /// Down the circle of fifths in a minor key, eight bars, resting on the
  /// V: in A minor, Am7 Dm7 G7 Cmaj7 Fmaj7 Bm7♭5 Esus4 E7, as in the
  /// first bars of Fly Me to the Moon (and in I Will Survive). The sus4 holds the
  /// V a bar before its third arrives.
  minorCircleOfFifths([
    ProgressionStep(0, ChordQuality.minor7, 'i'),
    ProgressionStep(5, ChordQuality.minor7, 'iv'),
    ProgressionStep(10, ChordQuality.dominant, '♭VII'),
    ProgressionStep(3, ChordQuality.major7, '♭III'),
    ProgressionStep(8, ChordQuality.major7, '♭VI'),
    ProgressionStep(2, ChordQuality.halfDiminished, 'ii'),
    ProgressionStep(7, ChordQuality.sus4, 'V'),
    ProgressionStep(7, ChordQuality.dominant, 'V'),
  ], minor: true),

  /// Twelve-bar blues: I I I I, IV IV I I, V IV I V, all dominant sevenths.
  blues([
    ProgressionStep(0, ChordQuality.dominant, 'I'),
    ProgressionStep(0, ChordQuality.dominant, 'I'),
    ProgressionStep(0, ChordQuality.dominant, 'I'),
    ProgressionStep(0, ChordQuality.dominant, 'I'),
    ProgressionStep(5, ChordQuality.dominant, 'IV'),
    ProgressionStep(5, ChordQuality.dominant, 'IV'),
    ProgressionStep(0, ChordQuality.dominant, 'I'),
    ProgressionStep(0, ChordQuality.dominant, 'I'),
    ProgressionStep(7, ChordQuality.dominant, 'V'),
    ProgressionStep(5, ChordQuality.dominant, 'IV'),
    ProgressionStep(0, ChordQuality.dominant, 'I'),
    ProgressionStep(7, ChordQuality.dominant, 'V'),
  ]),

  /// Minor blues, twelve bars: i i i i, iv iv i i, ♭VI V i V, as Im7 for
  /// four, IVm7 IVm7 Im7 Im7, ♭VI7 V7♭9 Im7 V7♭9. In C minor, Cm7 … Fm7 … A♭7 G7♭9.
  minorBlues([
    ProgressionStep(0, ChordQuality.minor7, 'i'),
    ProgressionStep(0, ChordQuality.minor7, 'i'),
    ProgressionStep(0, ChordQuality.minor7, 'i'),
    ProgressionStep(0, ChordQuality.minor7, 'i'),
    ProgressionStep(5, ChordQuality.minor7, 'iv'),
    ProgressionStep(5, ChordQuality.minor7, 'iv'),
    ProgressionStep(0, ChordQuality.minor7, 'i'),
    ProgressionStep(0, ChordQuality.minor7, 'i'),
    ProgressionStep(8, ChordQuality.dominant, '♭VI'),
    ProgressionStep(7, ChordQuality.dominantFlat9, 'V'),
    ProgressionStep(0, ChordQuality.minor7, 'i'),
    ProgressionStep(7, ChordQuality.dominantFlat9, 'V'),
  ], minor: true),

  /// Jazz blues, twelve bars with the ii–V's of a jam session, two chords
  /// in four of them: in F, F7 | B♭7 | F7 | Cm7 F7 | B♭7 | B° | F7 | D7 |
  /// Gm7 | C7 | F7 D7 | Gm7 C7, as in Straight, No Chaser. The B° (♯iv°) leads
  /// the IV back up to the I; the D7 (VI7) leads to the ii.
  jazzBlues(
    [
      ProgressionStep(0, ChordQuality.dominant, 'I'),
      ProgressionStep(5, ChordQuality.dominant, 'IV'),
      ProgressionStep(0, ChordQuality.dominant, 'I'),
      ProgressionStep(7, ChordQuality.minor7, 'v'),
      ProgressionStep(5, ChordQuality.dominant, 'IV'),
      ProgressionStep(6, ChordQuality.diminished, '♯iv'),
      ProgressionStep(0, ChordQuality.dominant, 'I'),
      ProgressionStep(9, ChordQuality.dominant, 'VI'),
      ProgressionStep(2, ChordQuality.minor7, 'ii'),
      ProgressionStep(7, ChordQuality.dominant, 'V'),
      ProgressionStep(0, ChordQuality.dominant, 'I'),
      ProgressionStep(2, ChordQuality.minor7, 'ii'),
    ],
    secondHalves: [
      null,
      null,
      null,
      ProgressionStep(0, ChordQuality.dominant, 'I'),
      null,
      null,
      null,
      null,
      null,
      null,
      ProgressionStep(9, ChordQuality.dominant, 'VI'),
      ProgressionStep(7, ChordQuality.dominant, 'V'),
    ],
  ),

  /// Major ii–V–I, closed by the VI7 that turns it around to the II: in C,
  /// Dm7 G7 Cmaj7 A7, and A7 leads back to Dm7.
  twoFiveOne([
    ProgressionStep(2, ChordQuality.minor7, 'ii'),
    ProgressionStep(7, ChordQuality.dominant, 'V'),
    ProgressionStep(0, ChordQuality.major7, 'I'),
    ProgressionStep(9, ChordQuality.dominant, 'VI'),
  ]),

  /// Minor ii–V–i with the I held for two bars: in C, Dm7♭5 G7♭9 Cm7 Cm7,
  /// as Blue Bossa ends. No turnaround: A♭7 (the tritone substitute of D7)
  /// wants to go to G, not back to Dm7♭5, and A7 would bring C♯ and E into
  /// the minor key. The V has the ♭9 of the minor key (see
  /// [ChordQuality.dominantFlat9]).
  minorTwoFiveOne([
    ProgressionStep(2, ChordQuality.halfDiminished, 'ii'),
    ProgressionStep(7, ChordQuality.dominantFlat9, 'V'),
    ProgressionStep(0, ChordQuality.minor7, 'i'),
    ProgressionStep(0, ChordQuality.minor7, 'i'),
  ], minor: true),

  /// I–VI–ii–V, the jazz turnaround that jazz musicians call the Anatole,
  /// as in the A section of I Got Rhythm: in C, Cmaj7 A7 Dm7 G7.
  oneSixTwoFive([
    ProgressionStep(0, ChordQuality.major7, 'I'),
    ProgressionStep(9, ChordQuality.dominant, 'VI'),
    ProgressionStep(2, ChordQuality.minor7, 'ii'),
    ProgressionStep(7, ChordQuality.dominant, 'V'),
  ]),

  /// Rhythm changes, the A section of I Got Rhythm: eight bars of two
  /// chords each, I–VI–ii–V twice a bar, then I I7 | IV ♯iv° | I VI | ii V.
  /// In B♭: B♭maj7 G7 | Cm7 F7 | B♭maj7 G7 | Cm7 F7 | B♭maj7 B♭7 |
  /// E♭maj7 E° | B♭maj7 G7 | Cm7 F7 (RF-ARM-21).
  rhythmChanges(
    [
      ProgressionStep(0, ChordQuality.major7, 'I'),
      ProgressionStep(2, ChordQuality.minor7, 'ii'),
      ProgressionStep(0, ChordQuality.major7, 'I'),
      ProgressionStep(2, ChordQuality.minor7, 'ii'),
      ProgressionStep(0, ChordQuality.major7, 'I'),
      ProgressionStep(5, ChordQuality.major7, 'IV'),
      ProgressionStep(0, ChordQuality.major7, 'I'),
      ProgressionStep(2, ChordQuality.minor7, 'ii'),
    ],
    secondHalves: [
      ProgressionStep(9, ChordQuality.dominant, 'VI'),
      ProgressionStep(7, ChordQuality.dominant, 'V'),
      ProgressionStep(9, ChordQuality.dominant, 'VI'),
      ProgressionStep(7, ChordQuality.dominant, 'V'),
      ProgressionStep(0, ChordQuality.dominant, 'I'),
      ProgressionStep(6, ChordQuality.diminished, '♯iv'),
      ProgressionStep(9, ChordQuality.dominant, 'VI'),
      ProgressionStep(7, ChordQuality.dominant, 'V'),
    ],
  ),

  /// Down the circle of fifths, eight bars, as in Autumn Leaves: in C,
  /// Dm7 G7 Cmaj7 Fmaj7 Bm7♭5 E7♭9 Am7 A7, and A7 turns it around to Dm7.
  /// E7♭9 is the V of A minor, so it has the ♭9 of that key.
  circleOfFifths([
    ProgressionStep(2, ChordQuality.minor7, 'ii'),
    ProgressionStep(7, ChordQuality.dominant, 'V'),
    ProgressionStep(0, ChordQuality.major7, 'I'),
    ProgressionStep(5, ChordQuality.major7, 'IV'),
    ProgressionStep(11, ChordQuality.halfDiminished, 'vii'),
    ProgressionStep(4, ChordQuality.dominantFlat9, 'III'),
    ProgressionStep(9, ChordQuality.minor7, 'vi'),
    ProgressionStep(9, ChordQuality.dominant, 'VI'),
  ]);

  const Progression(
    this.steps, {
    this.minor = false,
    this.secondHalves = const [],
  });

  /// The chords as written here, with their numerals: of each bar, the
  /// first.
  final List<ProgressionStep> steps;

  /// The chord each bar changes to halfway through, or null (see
  /// [Giro.secondHalves]); nothing for one chord a bar.
  final List<ProgressionStep?> secondHalves;

  /// The key is minor.
  final bool minor;

  /// The progression as Harmony plays it (see [Giro]).
  Giro get giro => _giros[this]!;

  /// The one whose chords are those of [giro], or null: a giro the player
  /// wrote.
  static Progression? of(Giro giro) => _byGiro[giro];

  static final _byGiro = {for (final p in values) p.giro: p};

  static final _giros = {
    for (final p in values)
      p: Giro(
        [for (final s in p.steps) GiroChord(s.degree, s.offset, s.quality)],
        minor: p.minor,
        secondHalves: [
          for (final s in p.secondHalves)
            s == null ? null : GiroChord(s.degree, s.offset, s.quality),
        ],
      ),
  };

  /// The section of the menu it is listed in.
  ProgressionSection get section => switch (this) {
    oneFiveSixFour ||
    oneSixFourFive ||
    pachelbel ||
    mixolydian ||
    andalusian ||
    minorCircleOfFifths => ProgressionSection.popRock,
    blues || minorBlues || jazzBlues => ProgressionSection.blues,
    _ => ProgressionSection.jazz,
  };
}

/// The sections of the progression menu, by genre, in this order.
enum ProgressionSection { popRock, blues, jazz }

/// A song to practise on, and the whole preset it sets in one tap: its key
/// (as a pitch class) and progression in Harmony with the way the piano
/// plays it, and the metronome's time signature and tempo, with its
/// subdivision and its click on 2 and 4 when the song asks for them. The
/// example songs are written here; the player's own are written by
/// the app's song page, with chords
/// of their own. The names are the songs' own and are not translated.
class ExampleSong {
  const ExampleSong(
    this.title,
    this.artist,
    this.pitchClass,
    this.progression,
    this.bpm,
    this.style, {
    this.signature = TimeSignature.fourFour,
    this.subdivision,
    this.backbeat,
  });

  final String title;

  /// Who wrote it or made it known: the artist of the famous recording, or
  /// for a jazz standard its composer ("Miles Davis"); may be empty.
  final String artist;

  /// The key, in semitones above C.
  final int pitchClass;
  final Progression progression;

  /// The tempo, counted in the beats of [signature].
  final int bpm;

  /// The metronome's time signature, 4/4 for every song of the list but
  /// the Canon, in 2/4: one with two chords a bar has them in its giro
  /// (RF-ARM-21).
  final TimeSignature signature;

  /// How the piano plays it, as the song is played: a jazz standard over
  /// a walking bass, the bossa nova arpeggiated, the slow anthem held a
  /// bar, the rest struck on every beat (a shuffle blues is not walked).
  final HarmonyStyle style;

  /// What fills each beat of the metronome; null leaves the player's.
  final Subdivision? subdivision;

  /// Whether the click falls on 2 and 4 only; null leaves the player's.
  final bool? backbeat;
}

/// The songs offered, in the order of the progression menu; none is in
/// D♭ or G♭, so there is no spelling to choose.
const exampleSongs = [
  ExampleSong(
    'Stand by Me',
    'Ben E. King',
    9,
    Progression.oneSixFourFive,
    118,
    HarmonyStyle.beat,
  ),
  ExampleSong(
    'With or Without You',
    'U2',
    2,
    Progression.oneFiveSixFour,
    110,
    HarmonyStyle.held,
  ),
  // Two seconds a chord, as the Canon goes: room to tune each one.
  ExampleSong(
    'Canon in D',
    'Johann Pachelbel',
    2,
    Progression.pachelbel,
    60,
    HarmonyStyle.arpeggio,
    signature: TimeSignature.twoFour,
  ),
  ExampleSong(
    "Sweet Child O' Mine",
    "Guns N' Roses",
    2,
    Progression.mixolydian,
    125,
    HarmonyStyle.beat,
  ),
  ExampleSong(
    'Hit the Road Jack',
    'Ray Charles',
    9,
    Progression.andalusian,
    144,
    HarmonyStyle.beat,
  ),
  ExampleSong(
    'Fly Me to the Moon',
    'Frank Sinatra',
    9,
    Progression.minorCircleOfFifths,
    116,
    HarmonyStyle.beat,
  ),
  ExampleSong(
    'Sweet Home Chicago',
    'Robert Johnson',
    4,
    Progression.blues,
    100,
    HarmonyStyle.beat,
  ),
  ExampleSong(
    'Mr. P.C.',
    'John Coltrane',
    0,
    Progression.minorBlues,
    132,
    HarmonyStyle.walking,
  ),
  ExampleSong(
    'Straight, No Chaser',
    'Thelonious Monk',
    5,
    Progression.jazzBlues,
    120,
    HarmonyStyle.walking,
  ),
  ExampleSong(
    'Tune Up',
    'Miles Davis',
    2,
    Progression.twoFiveOne,
    120,
    HarmonyStyle.walking,
  ),
  ExampleSong(
    'Blue Bossa',
    'Kenny Dorham',
    0,
    Progression.minorTwoFiveOne,
    126,
    HarmonyStyle.arpeggio,
  ),
  // The whole A section, two chords a bar (RF-ARM-21).
  ExampleSong(
    'I Got Rhythm',
    'George Gershwin',
    10,
    Progression.rhythmChanges,
    120,
    HarmonyStyle.walking,
  ),
  ExampleSong(
    'Autumn Leaves',
    'Joseph Kosma',
    7,
    Progression.circleOfFifths,
    112,
    HarmonyStyle.walking,
  ),
];
