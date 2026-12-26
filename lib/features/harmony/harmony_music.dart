import 'package:flutter/foundation.dart';

import '../../audio/piano_sound.dart';
import '../../audio/pitch.dart';
import 'harmony.dart';

/// What the harmony plays on its note: the note alone, a chord built on it,
/// or a progression in its key.
enum HarmonyVoicing { root, chord, progression }

/// A chord as the harmony plays it.
typedef HarmonyChord = ({int root, ChordQuality quality});

/// What Harmony plays, as music, and how it is written: the note touched
/// (the root, or the key of a progression), the note alone, a chord on it
/// or a giro in its key, the bar the giro starts from, and the black keys
/// written with a flat. Nothing here sounds or keeps time: the
/// HarmonyController plays it. Each change makes a new one, so that a giro
/// read from here never changes under whoever holds it.
@immutable
class HarmonyMusic {
  HarmonyMusic({
    this.pitchClass = 9,
    this.voicing = HarmonyVoicing.root,
    this.chordVoicing = HarmonyVoicing.root,
    this.chord = ChordQuality.major,
    Progression? progression,
    Giro? giro,
    this.startBar = 0,
    Set<int> flats = const {},
  }) : progression = progression ?? Progression.values.first,
       giro = giro ?? (progression ?? Progression.values.first).giro,
       flats = Set.unmodifiable(flats.where(respellable.contains)) {
    if (startBar < 0 || startBar >= this.giro.length) {
      throw RangeError.range(startBar, 0, this.giro.length - 1, 'startBar');
    }
  }

  /// The one octave the root is played in (scientific numbering: A3 is
  /// 220 Hz, C3 131 Hz): low enough to sit with a bass or a cello, high
  /// enough for a guitar, a voice or a wind, and above what a phone speaker
  /// can hardly play (about 120 Hz).
  static const rootOctave = 3;

  /// The note touched, in semitones above C: the root, or the key.
  final int pitchClass;

  final HarmonyVoicing voicing;

  /// The last of [HarmonyVoicing.root] and [HarmonyVoicing.chord] chosen, to
  /// come back to from a progression.
  final HarmonyVoicing chordVoicing;

  /// The chord built on the note, in Chord mode.
  final ChordQuality chord;

  /// The progression chosen in the menu.
  final Progression progression;

  /// The giro played: [progression]'s.
  final Giro giro;

  /// The bar of [giro] a progression starts from, 0 for the first
  /// (RF-ARM-20).
  final int startBar;

  /// The black keys that may be written either way, C♯/D♭ and F♯/G♭.
  static const respellable = {1, 6};

  /// Which of [respellable] are written with a flat.
  final Set<int> flats;

  /// The note touched, in [rootOctave].
  Note get note => Note(pitchClass, rootOctave);

  /// How many bars a progression lasts.
  int get bars => giro.length;

  /// Whether the circle shows the key: with a progression selected, the
  /// note chosen is its key, playing or not.
  bool get showsKey => voicing == HarmonyVoicing.progression;

  /// The key is minor (see [Giro.minor]).
  bool get keyIsMinor => giro.minor;

  HarmonyMusic copyWith({
    int? pitchClass,
    HarmonyVoicing? voicing,
    HarmonyVoicing? chordVoicing,
    ChordQuality? chord,
    int? startBar,
    Set<int>? flats,
  }) => HarmonyMusic(
    pitchClass: pitchClass ?? this.pitchClass,
    voicing: voicing ?? this.voicing,
    chordVoicing: chordVoicing ?? this.chordVoicing,
    chord: chord ?? this.chord,
    progression: progression,
    giro: giro,
    startBar: startBar ?? this.startBar,
    flats: flats ?? this.flats,
  );

  /// Another progression, from its first bar.
  HarmonyMusic withProgression(Progression progression) => HarmonyMusic(
    pitchClass: pitchClass,
    voicing: voicing,
    chordVoicing: chordVoicing,
    chord: chord,
    progression: progression,
    flats: flats,
  );

  /// [giro] played in the place of the progression's own, from its first
  /// bar.
  HarmonyMusic withGiro(Giro giro) => HarmonyMusic(
    pitchClass: pitchClass,
    voicing: voicing,
    chordVoicing: chordVoicing,
    chord: chord,
    progression: progression,
    giro: giro,
    flats: flats,
  );

  /// [pitchClass] written the other way, C♯ as D♭ and back, if it can be.
  HarmonyMusic respelled(int pitchClass) {
    if (!respellable.contains(pitchClass)) return this;
    final flats = {...this.flats};
    if (!flats.remove(pitchClass)) flats.add(pitchClass);
    return copyWith(flats: flats);
  }

  /// True when [pitchClass] is written with a flat (D♭, G♭).
  bool spelledFlat(int pitchClass) => flats.contains(pitchClass);

  /// The chord of [bar] of the giro (0 for the first), in the key touched.
  /// [held]: as the held tone plays it, the 7♭9 without its ♭9, which held
  /// on is a half step that beats against the root and gets in the way of
  /// tuning (the piano plays it whole).
  HarmonyChord barChord(int bar, {bool held = false}) =>
      _inKey(giro.bars[bar], held: held);

  /// The chord [bar] of the giro changes to halfway through, in the key
  /// touched (see [barChord]); null for a bar of one chord.
  HarmonyChord? secondHalfChord(int bar, {bool held = false}) {
    final chord = giro.secondHalf(bar);
    return chord == null ? null : _inKey(chord, held: held);
  }

  HarmonyChord _inKey(GiroChord chord, {required bool held}) => (
    root: (pitchClass + chord.offset) % 12,
    quality: held && chord.quality == ChordQuality.dominantFlat9
        ? ChordQuality.dominant
        : chord.quality,
  );

  /// What sounds at [bar] of the giro (see [barChord]): null for the note
  /// alone, the chord on the note in Chord mode, whatever the bar.
  /// [half] 1: the chord of the second half of a bar of two (see
  /// [splits]); the bar's only chord in a bar of one.
  HarmonyChord? chordAt(int bar, {bool held = false, int half = 0}) =>
      switch (voicing) {
        HarmonyVoicing.root => null,
        HarmonyVoicing.chord => (root: pitchClass, quality: chord),
        HarmonyVoicing.progression =>
          half == 1 && splits(bar)
              ? secondHalfChord(bar, held: held)
              : barChord(bar, held: held),
      };

  /// Whether [bar] of a progression holds two chords, one a half.
  bool splits(int bar) => showsKey && giro.secondHalf(bar) != null;

  /// The letter (0 = C … 6 = B) the key is written with: C♯ or D♭, F♯ or
  /// G♭ as chosen (see [respelled]), the usual one for the others.
  /// A minor key on G♯/A♭ is G♯ minor (five sharps), as everyone writes
  /// it, not A♭ minor (seven flats); A♭ major stays A♭ (four flats).
  int get keyLetter => showsKey && keyIsMinor && pitchClass == 8
      ? letterOf(7)
      : letterOf(pitchClass, flat: spelledFlat(pitchClass));

  /// The letter the root of [bar] of the giro is written with, counted up
  /// the scale from the key, so that each chord is spelled as in its key:
  /// in C♯ minor, II–V–I is D♯ø G♯7 C♯m, not E♭ø A♭7 C♯m.
  int barLetter(int bar) => (keyLetter + giro.bars[bar].degree) % 7;

  /// The letter the root of the second chord of [bar] is written with, as
  /// [barLetter]; [barLetter] itself for a bar of one chord.
  int secondHalfLetter(int bar) {
    final chord = giro.secondHalf(bar);
    return chord == null ? barLetter(bar) : (keyLetter + chord.degree) % 7;
  }

  /// The letter of the root at [bar] ([half] as in [chordAt]): [barLetter]
  /// in a progression, the key's letter otherwise.
  int letterAt(int bar, {int half = 0}) => !showsKey
      ? keyLetter
      : half == 1
      ? secondHalfLetter(bar)
      : barLetter(bar);

  static const _majorScale = [0, 2, 4, 5, 7, 9, 11];
  static const _minorScale = [0, 2, 3, 5, 7, 8, 10];

  /// The seven notes of the key (natural minor for a minor key), as pitch
  /// classes; empty when the circle shows no key.
  Set<int> get keyNotes => showsKey
      ? {
          for (final s in keyIsMinor ? _minorScale : _majorScale)
            (pitchClass + s) % 12,
        }
      : const {};

  /// The letter (0 = C … 6 = B) [pitchClass] is written with in the key, so
  /// that each letter is used once (G♭ major has C♭, not B), or null if the
  /// note is not in the key.
  int? keyLetterOf(int pitchClass) {
    if (!showsKey) return null;
    final degree = (keyIsMinor ? _minorScale : _majorScale).indexOf(
      (pitchClass - this.pitchClass + 12) % 12,
    );
    return degree < 0 ? null : (keyLetter + degree) % 7;
  }

  /// The notes of [chord], root first, each as its pitch class and the
  /// letter (0 = C … 6 = B) it is written with, spelled by thirds from
  /// [rootLetter], the letter of its root: C E G, D♭ F A♭, B D♯ F♯ A.
  static List<({int pitchClass, int letter})> spelledChord(
    HarmonyChord chord,
    int rootLetter,
  ) => [
    (pitchClass: chord.root, letter: rootLetter),
    for (final (i, s) in chord.quality.semitones.indexed)
      (
        pitchClass: (chord.root + s) % 12,
        letter: (rootLetter + chord.quality.letterSteps[i]) % 7,
      ),
  ];

  /// Whether [pitchClass] may be written the other way now: C♯/D♭ or
  /// F♯/G♭, unless the key shown writes it one way (C♯ in A major), but
  /// always the key's own tonic.
  bool canRespell(int pitchClass) =>
      respellable.contains(pitchClass) &&
      (keyLetterOf(pitchClass) == null || pitchClass == this.pitchClass);

  /// The letter [pitchClass] would be written with the other way: D♭'s
  /// when it is written C♯, and back.
  int respellingLetter(int pitchClass) =>
      letterOf(pitchClass, flat: !spelledFlat(pitchClass));

  /// The letter [pitchClass] is written with on the circle: as the key
  /// writes it (C♭ in G♭ major); out of the key but in [heard], the chord
  /// sounding whose root is written with [heardLetter], as the chord writes
  /// it (D♯ in B7, G♭ in A♭7); otherwise as chosen (see [respelled]).
  int circleLetter(int pitchClass, {HarmonyChord? heard, int heardLetter = 0}) {
    if (keyLetterOf(pitchClass) case final letter?) return letter;
    if (heard != null) {
      for (final note in spelledChord(heard, heardLetter)) {
        if (note.pitchClass == pitchClass) return note.letter;
      }
    }
    return letterOf(pitchClass, flat: spelledFlat(pitchClass));
  }

  /// The Roman numerals of the giro by the pitch class of the root they
  /// stand on ("ii" on E in D, or "vi · VI" where two chords share a root);
  /// empty outside a progression.
  Map<int, String> get degreeLabels {
    if (!showsKey) return const {};
    final labels = <int, List<String>>{};
    for (final chord in giro.bars) {
      final root = (pitchClass + chord.offset) % 12;
      final list = labels.putIfAbsent(root, () => []);
      if (!list.contains(chord.numeral)) list.add(chord.numeral);
    }
    return {for (final e in labels.entries) e.key: e.value.join(' · ')};
  }

  /// The frequencies of [chord] tuned to [a4], the root first; the note
  /// alone for null.
  List<double> frequenciesOf(HarmonyChord? chord, {required double a4}) {
    final root = Note(chord?.root ?? pitchClass, rootOctave).frequency(a4: a4);
    final ratios = chord == null ? [1.0] : chord.quality.ratios;
    return [for (final r in ratios) root * r];
  }

  /// The chords the piano plays, one a bar, in the order written from the
  /// first bar (the loop is mixed as the giro goes, the walking bass
  /// closing it on its own last bar, and heard from the bar it starts
  /// from): MIDI numbers, the root in [rootOctave] as the bass, the other
  /// notes close together from C4 up, in one place on the keyboard whatever
  /// the chord, so that from one chord to the next they move as little as
  /// they can, as a pianist's hand does.
  List<PianoChord> get pianoChords => [
    if (showsKey)
      for (var bar = 0; bar < bars; bar++) _voiced(barChord(bar))
    else
      _voiced(chordAt(0)),
  ];

  /// [c] on the piano (see [pianoChords]); null for the note alone, which
  /// the piano plays as the root.
  PianoChord _voiced(HarmonyChord? c) {
    const bass = (rootOctave + 1) * 12;
    const floor = bass + 12;
    if (c == null) return [bass + pitchClass];
    final upper = [
      for (final s in c.quality.semitones) floor + (c.root + s - floor) % 12,
    ]..sort();
    return [bass + c.root, ...upper];
  }

  /// The chords the piano changes to halfway through the bars of
  /// [pianoChords], voiced as they are; null for a bar of one chord, and
  /// none outside a progression.
  List<PianoChord?> get pianoSecondHalves {
    if (!showsKey) return const [];
    return [
      for (var bar = 0; bar < giro.secondHalves.length; bar++)
        switch (secondHalfChord(bar)) {
          null => null,
          final c => _voiced(c),
        },
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is HarmonyMusic &&
      other.pitchClass == pitchClass &&
      other.voicing == voicing &&
      other.chordVoicing == chordVoicing &&
      other.chord == chord &&
      other.progression == progression &&
      other.giro == giro &&
      other.startBar == startBar &&
      setEquals(other.flats, flats);

  @override
  int get hashCode => Object.hash(
    pitchClass,
    voicing,
    chordVoicing,
    chord,
    progression,
    giro,
    startBar,
    Object.hashAllUnordered(flats),
  );
}
