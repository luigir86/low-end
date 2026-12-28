import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/pitch.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/harmony/harmony_names.dart';

import 'degree_labels.dart';

/// The giro as data and what Harmony plays as music (HarmonyMusic), apart
/// from the controller that plays it: the progressions read the same
/// as before, and a giro that is not one of them goes through all the same.
void main() {
  group('the giro', () {
    test('each progression reads as written: numerals, degrees, roots, '
        'chords, length and mode', () {
      for (final p in Progression.values) {
        final giro = p.giro;
        expect(giro.length, p.steps.length, reason: p.name);
        expect(giro.minor, p.minor, reason: p.name);
        for (final (i, step) in p.steps.indexed) {
          final chord = giro.bars[i];
          expect(chord.numeral, step.numeral, reason: '${p.name} bar $i');
          expect(chord.degree, step.degree, reason: '${p.name} bar $i');
          expect(chord.offset, step.offset, reason: '${p.name} bar $i');
          expect(chord.quality, step.quality, reason: '${p.name} bar $i');
        }
      }
    });

    test('a numeral follows from the chord, not from text', () {
      expect(const GiroChord(2, 3, ChordQuality.major).numeral, '♭III');
      expect(const GiroChord(3, 6, ChordQuality.major).numeral, '♯IV');
      expect(const GiroChord(1, 2, ChordQuality.halfDiminished).numeral, 'ii');
      expect(const GiroChord(4, 7, ChordQuality.sus4).numeral, 'V');
      expect(const GiroChord(6, 11, ChordQuality.diminished).numeral, 'vii');
    });

    test('is a value: equal when its chords are, and cannot change', () {
      expect(Progression.blues.giro, Giro(Progression.blues.giro.bars));
      expect(
        Progression.minorBlues.giro,
        isNot(Giro(Progression.minorBlues.giro.bars)),
        reason: 'the mode counts',
      );
      expect(
        () => Progression.blues.giro.bars.add(
          const GiroChord(0, 0, ChordQuality.major),
        ),
        throwsUnsupportedError,
      );
      expect(() => Giro(const []), throwsArgumentError);
    });
  });

  group('the music of Harmony', () {
    HarmonyMusic giroIn(int key, Progression p) => HarmonyMusic(
      pitchClass: key,
      voicing: HarmonyVoicing.progression,
      progression: p,
    );

    test('a bar of the giro in the key touched, spelled in its key', () {
      // The blues in F: bar 5 is B♭7, written with a B.
      final blues = giroIn(5, Progression.blues);
      expect(blues.barChord(4), (root: 10, quality: ChordQuality.dominant));
      expect(blues.barLetter(4), letterOf(11));
      // II–V–I in C♯ minor: D♯ø, not E♭ø.
      final minor = giroIn(1, Progression.minorTwoFiveOne);
      expect(minor.barLetter(0), letterOf(2));
      // G♯ minor, not A♭ minor; A♭ major stays A♭.
      expect(giroIn(8, Progression.minorBlues).keyLetter, letterOf(7));
      expect(giroIn(8, Progression.blues).keyLetter, letterOf(8, flat: true));
    });

    test('the giri added on 28/12 read as their songs are played', () {
      String chords(int key, Progression p) =>
          giroChords(giroIn(key, p), NoteNames.letters);
      expect(
        chords(2, Progression.pachelbel),
        'D | A | B− | F♯− | G | D | G | A',
      );
      expect(chords(4, Progression.mixolydian), 'E | D | A | E');
      expect(
        chords(9, Progression.minorCircleOfFifths),
        'A−7 | D−7 | G7 | CΔ7 | FΔ7 | Bø | Esus4 | E7',
      );
      expect(
        chords(5, Progression.jazzBlues),
        'F7 | B♭7 | F7 | C−7 F7 | B♭7 | B° | F7 | D7 | G−7 | C7 | F7 D7 | '
        'G−7 C7',
      );
    });

    test('the held tone plays the 7♭9 without its ♭9', () {
      final m = giroIn(0, Progression.minorTwoFiveOne);
      expect(m.barChord(1).quality, ChordQuality.dominantFlat9);
      expect(m.barChord(1, held: true).quality, ChordQuality.dominant);
    });

    test('what sounds: the note alone, the chord on it, or the bar', () {
      final m = HarmonyMusic(pitchClass: 2, chord: ChordQuality.minor7);
      expect(m.chordAt(3), isNull);
      expect(m.copyWith(voicing: HarmonyVoicing.chord).chordAt(3), (
        root: 2,
        quality: ChordQuality.minor7,
      ));
      expect(
        m
            .copyWith(voicing: HarmonyVoicing.progression)
            .withGiro(Progression.oneSixFourFive.giro)
            .chordAt(1),
        (root: 11, quality: ChordQuality.minor),
      );
    });

    test('the key: its notes, their letters, the numerals on them', () {
      final c = giroIn(0, Progression.circleOfFifths);
      expect(c.keyNotes, {0, 2, 4, 5, 7, 9, 11});
      expect(c.keyLetterOf(11), letterOf(11));
      expect(c.keyLetterOf(1), isNull);
      expect(degreeLabels(c)[9], 'vi · VI');
      // G♭ major has C♭, not B.
      final gFlat = HarmonyMusic(
        pitchClass: 6,
        voicing: HarmonyVoicing.progression,
        flats: {6},
      );
      expect(gFlat.keyLetterOf(11), letterOf(0));
      expect(HarmonyMusic().keyNotes, isEmpty);
      expect(degreeLabels(HarmonyMusic()), isEmpty);
    });

    test('a chord is spelled by thirds from its root\'s letter', () {
      // B7: B D♯ F♯ A, not E♭ or G♭.
      expect(
        HarmonyMusic.spelledChord((
          root: 11,
          quality: ChordQuality.dominant,
        ), letterOf(11)),
        [
          (pitchClass: 11, letter: 6),
          (pitchClass: 3, letter: 1),
          (pitchClass: 6, letter: 3),
          (pitchClass: 9, letter: 5),
        ],
      );
      // A♭7: A♭ C E♭ G♭.
      expect(
        HarmonyMusic.spelledChord((
          root: 8,
          quality: ChordQuality.dominant,
        ), letterOf(8, flat: true)).map((n) => n.letter),
        [5, 0, 2, 4],
      );
    });

    test('a note on the circle: as the key writes it, then as the chord '
        'heard writes it, then as chosen', () {
      // G♭ major: B is C♭.
      final gFlat = HarmonyMusic(
        pitchClass: 6,
        voicing: HarmonyVoicing.progression,
        flats: {6},
      );
      expect(gFlat.circleLetter(11), letterOf(0));
      // Out of the key and of the chord: as chosen.
      final plain = HarmonyMusic();
      expect(plain.circleLetter(6), letterOf(6));
      expect(plain.respelled(6).circleLetter(6), letterOf(6, flat: true));
      // In the chord heard, as the chord writes it: G♭ in A♭7, even with
      // F♯ chosen.
      const aFlat7 = (root: 8, quality: ChordQuality.dominant);
      expect(
        plain.circleLetter(
          6,
          heard: aFlat7,
          heardLetter: letterOf(8, flat: true),
        ),
        letterOf(6, flat: true),
      );
      // The key wins over the chord: in C major, F stays F.
      final c = giroIn(0, Progression.oneSixFourFive);
      expect(
        c.circleLetter(5, heard: aFlat7, heardLetter: letterOf(8, flat: true)),
        letterOf(5),
      );
    });

    test('C♯ and F♯ may be written the other way, unless the key writes '
        'them, but always the key\'s own tonic', () {
      final plain = HarmonyMusic();
      expect(plain.canRespell(1), isTrue);
      expect(plain.canRespell(3), isFalse);
      expect(plain.respellingLetter(1), letterOf(1, flat: true));
      expect(plain.respelled(1).respellingLetter(1), letterOf(1));
      // A major writes C♯: no tab. F♯ minor on its own tonic: a tab.
      expect(giroIn(9, Progression.oneSixFourFive).canRespell(1), isFalse);
      expect(giroIn(6, Progression.oneSixFourFive).canRespell(6), isTrue);
    });

    test('the piano\'s chords, in the order written, in one place on the '
        'keyboard', () {
      final m = giroIn(0, Progression.oneSixFourFive);
      expect(m.pianoChords, [
        [48, 64, 67], // C: C3, E4 G4
        [57, 60, 64], // Am: A3, C4 E4
        [53, 60, 69], // F: F3, C4 A4
        [55, 62, 65, 71], // G7: G3, D4 F4 B4
      ]);
      expect(HarmonyMusic(pitchClass: 9).pianoChords, [
        [57],
      ]);
    });

    test('spelling, start bar and another progression', () {
      final m = giroIn(1, Progression.blues);
      expect(m.respelled(1).spelledFlat(1), isTrue);
      expect(m.respelled(1).respelled(1).spelledFlat(1), isFalse);
      expect(m.respelled(2), m, reason: 'D has one spelling');
      expect(m.copyWith(startBar: 11).startBar, 11);
      expect(() => m.copyWith(startBar: 12), throwsRangeError);
      final other = m
          .copyWith(startBar: 6)
          .withGiro(Progression.andalusian.giro);
      expect(other.startBar, 0);
      expect(other.giro, Progression.andalusian.giro);
      expect(other.pitchClass, 1);
    });

    test('a giro that is none of the progressions goes through all the '
        'same', () {
      // I–♭III–IV–I, in E.
      final giro = Giro(const [
        GiroChord(0, 0, ChordQuality.major),
        GiroChord(2, 3, ChordQuality.major),
        GiroChord(3, 5, ChordQuality.major),
        GiroChord(0, 0, ChordQuality.major),
      ]);
      final m = HarmonyMusic(
        pitchClass: 4,
        voicing: HarmonyVoicing.progression,
        giro: giro,
      );
      expect(m.bars, 4);
      expect(m.barChord(1), (root: 7, quality: ChordQuality.major));
      expect(m.barLetter(1), letterOf(7));
      expect(degreeLabels(m)[7], '♭III');
      expect(m.pianoChords, hasLength(4));
      expect(m.copyWith(pitchClass: 5).giro, giro);
    });
  });

  test('the controller plays its music: each choice is a new value', () {
    final harmony = HarmonyController(SilentToneOutput());
    final before = harmony.music;
    harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setProgression(Progression.blues)
      ..setStartBar(4)
      ..setPitchClass(5)
      ..toggleSpelling(1);
    expect(before, HarmonyMusic(), reason: 'the old value did not change');
    expect(harmony.music.giro, Progression.blues.giro);
    expect(harmony.music.startBar, 4);
    expect(harmony.music.pitchClass, 5);
    expect(harmony.music.spelledFlat(1), isTrue);
    expect(harmony.music.voicing, HarmonyVoicing.progression);
    harmony.dispose();
  });
}
