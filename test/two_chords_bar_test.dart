import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/click_sound.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/walking_bass.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/harmony/harmony_music.dart';
import 'package:low_end/features/metronome/time_signature.dart';

/// Pure tones in place of the piano: each recorded note a sine at its own
/// pitch, so what is played can be told by its frequency.
PianoSamples _tones() {
  const rate = PianoSamples.sampleRate;
  return PianoSamples.mono({
    for (final midi in PianoSamples.roots)
      midi: Float32List.fromList([
        for (var i = 0; i < rate * 5; i++)
          0.5 * math.sin(2 * math.pi * _hz(midi) * i / rate),
      ]),
  });
}

double _hz(int midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

/// How strong [midi] is in [s] from [from] for [length] seconds.
double _power(Float64List s, int midi, double from, double length) {
  const rate = ClickSound.sampleRate;
  var re = 0.0, im = 0.0;
  final start = (from * rate).round();
  for (var i = start; i < start + (length * rate).round(); i++) {
    final a = 2 * math.pi * _hz(midi) * i / rate;
    re += s[i] * math.cos(a);
    im += s[i] * math.sin(a);
  }
  return re * re + im * im;
}

void main() {
  // C major, then G7 halfway through the bar: E (64) only in C, B (71) only
  // in G7, as the app voices them (the root in octave 3, the rest from C4).
  const c = [48, 64, 67, 72];
  const g7 = [43, 62, 65, 67, 71];
  final samples = _tones();

  Float64List loop(
    PianoStyle style, {
    TimeSignature signature = TimeSignature.fourFour,
    List<PianoChord?> secondHalves = const [g7],
  }) => PianoSound.loop(
    samples: samples,
    // Two bars, the second C alone, so that what rings on from the end of
    // the first does not come round over its start.
    chords: const [c, c],
    style: style,
    // A beat a second: 4/4 is four seconds a bar.
    bpm: 60,
    signature: signature,
    secondHalves: secondHalves,
  );

  group('where a bar of two chords changes chord', () {
    test('halfway where the bar halves, after the middle where it does '
        'not, half the beat in 1/1', () {
      expect(
        {for (final s in TimeSignature.all) s.label: s.chordChange},
        {
          '1/1': 0.5,
          '2/4': 1,
          '3/4': 2,
          '4/4': 2,
          '5/4': 3,
          '6/8': 3,
          '7/8': 4,
          '9/8': 6,
          '12/8': 6,
        },
      );
    });
  });

  group('a giro with two chords in a bar', () {
    const one = GiroChord(0, 0, ChordQuality.major7);
    const six = GiroChord(5, 9, ChordQuality.dominant);
    const two = GiroChord(1, 2, ChordQuality.minor7);
    const five = GiroChord(4, 7, ChordQuality.dominant);

    test('reads the same however many bars of one chord end its halves', () {
      final a = Giro([one, two], secondHalves: [six, five]);
      expect(
        Giro([one, two], secondHalves: [six, null]),
        Giro([one, two], secondHalves: [six]),
      );
      expect(a, isNot(Giro([one, two])));
      expect(Giro([one, two], secondHalves: [null, null]), Giro([one, two]));
      expect(a.secondHalf(0), six);
      expect(Giro([one, two]).secondHalf(1), isNull);
      expect('$a', 'I VI–ii V');
    });

    test('cannot have more halves than bars', () {
      expect(() => Giro([one], secondHalves: [six, five]), throwsArgumentError);
    });

    test('gives the piano the second halves in the key touched', () {
      final music = HarmonyMusic(
        pitchClass: 10,
        voicing: HarmonyVoicing.progression,
        giro: Giro([one, two], secondHalves: [six, five]),
      );
      // In B♭: G7 and F7, voiced as the bars are.
      expect(music.pianoSecondHalves, [
        [55, 62, 65, 71],
        [53, 60, 63, 69],
      ]);
      expect(
        music.copyWith(voicing: HarmonyVoicing.chord).pianoSecondHalves,
        isEmpty,
      );
    });

    test('only Rhythm changes, in every bar, and the jazz blues have them '
        'in the menu', () {
      for (final p in Progression.values) {
        if (p == Progression.rhythmChanges || p == Progression.jazzBlues) {
          continue;
        }
        expect(p.giro.secondHalves, isEmpty, reason: p.name);
      }
      final rhythm = Progression.rhythmChanges.giro;
      expect(rhythm.length, 8);
      expect(rhythm.secondHalves.nonNulls, hasLength(8));
      expect(rhythm.toString(), 'I VI–ii V–I VI–ii V–I I–IV ♯iv–I VI–ii V');
      // The ii–V's of a jam session: into the IV, and the turnaround.
      final blues = Progression.jazzBlues.giro;
      expect(blues.length, 12);
      expect(blues.secondHalves.nonNulls, hasLength(3));
      expect(blues.toString(), 'I–IV–I–v I–IV–♯iv–I–VI–ii–V–I VI–ii V');
    });
  });

  group('the piano plays the second chord from the half of the bar', () {
    for (final style in [PianoStyle.bar, PianoStyle.beat, PianoStyle.walking]) {
      test(style.name, () {
        final s = loop(style);
        // B: not before the half (the walking piano pushes the second
        // chord in a third of a beat early), then there.
        expect(
          _power(s, 71, 2.1, 1.5),
          greaterThan(100 * _power(s, 71, 0.2, 1.3)),
        );
        // E: the other way round.
        expect(
          _power(s, 64, 0.2, 0.5),
          greaterThan(100 * _power(s, 64, 2.6, 1.2)),
        );
      });
    }

    test('harmony: the second root struck on the half', () {
      // The first rings on under it, as every strike of this style rings
      // into the next.
      final s = loop(PianoStyle.drone);
      expect(
        _power(s, 43, 2.1, 1.5),
        greaterThan(100 * _power(s, 43, 0.2, 1.5)),
      );
    });

    test('arpeggio: up from each root, the root on the half', () {
      final s = loop(PianoStyle.arpeggio);
      // G2 struck on beat 3, not before.
      expect(
        _power(s, 43, 2.05, 0.8),
        greaterThan(100 * _power(s, 43, 0.05, 1.8)),
      );
      // The note above it on beat 4.
      expect(
        _power(s, 62, 3.05, 0.8),
        greaterThan(100 * _power(s, 62, 0.05, 1.8)),
      );
    });

    test('in 1/1 halfway through the beat', () {
      final s = loop(PianoStyle.bar, signature: TimeSignature.oneOne);
      expect(
        _power(s, 71, 0.55, 0.4),
        greaterThan(100 * _power(s, 71, 0.05, 0.4)),
      );
    });

    test('in 3/4 on the third beat', () {
      final s = loop(PianoStyle.beat, signature: TimeSignature.threeFour);
      expect(
        _power(s, 71, 2.1, 0.8),
        greaterThan(100 * _power(s, 71, 0.2, 1.6)),
      );
    });

    test('a loop with no second halves is the loop of one chord a bar', () {
      for (final style in PianoStyle.values) {
        expect(
          loop(style, secondHalves: const [null]),
          loop(style, secondHalves: const []),
          reason: style.name,
        );
      }
    });
  });

  group('the walking bass over a bar of two chords', () {
    String line(TimeSignature signature) => [
      for (final n in WalkingBass.line(
        const [c, c],
        signature,
        secondHalves: const [g7],
      ))
        if (n.layer != 2) '${n.at}:${n.midi % 12}',
    ].join(' ');

    test('in 4/4 walks two notes a chord, each from its root', () {
      final notes = WalkingBass.line(
        const [c, c],
        TimeSignature.fourFour,
        secondHalves: const [g7],
      );
      final firstBar = [
        for (final n in notes)
          if (n.at < 4) n,
      ];
      expect([for (final n in firstBar) n.at], [0, 1, 2, 3]);
      expect(firstBar[0].midi % 12, 0);
      expect(firstBar[2].midi % 12, 7);
      // Each half ends on a note leading into the chord after it.
      expect((firstBar[1].midi - firstBar[2].midi).abs(), lessThan(8));
    });

    test('in 3/4 as 2 + 1, in 1/1 halfway through the beat', () {
      expect(line(TimeSignature.threeFour), startsWith('0.0:0 1.0:'));
      expect(line(TimeSignature.threeFour), contains('2.0:7'));
      expect(line(TimeSignature.oneOne), startsWith('0.0:0 0.5:7'));
    });

    test('the piano pushes the second chord in on the "and" of two', () {
      final comping = WalkingBass.comping(
        const [c],
        TimeSignature.fourFour,
        secondHalves: const [g7],
      );
      expect(
        [for (final x in comping) x.at.toStringAsFixed(2)],
        ['0.00', '1.67'],
      );
      expect(comping[1].notes, [62, 65, 67, 71]);
    });
  });
}
