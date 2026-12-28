import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/click_sound.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/walking_bass.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/metronome/metronome_controller.dart';
import 'package:low_end/features/metronome/time_signature.dart';
import 'package:low_end/features/songs/example_song.dart';

double _hz(int midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

Int16List _sine(double hz, int length) => Int16List.fromList([
  for (var i = 0; i < length; i++)
    (16000 * math.sin(2 * math.pi * hz * i / BassSamples.sampleRate)).round(),
]);

/// A double bass of pure tones: every take of every note a sine at its own
/// pitch, two seconds long, put out of tune as the recordings are so that
/// it comes out right.
BassSamples _sines() => BassSamples({
  for (final root in BassSamples.roots)
    root: {
      for (final MapEntry(key: layer, value: n) in BassSamples.takes.entries)
        layer: [
          for (var t = 0; t < n; t++)
            _sine(
              _hz(root) *
                  math.pow(2, BassSamples.tuning[root]![layer]![t] / 1200),
              BassSamples.sampleRate * 2,
            ),
        ],
    },
});

double _power(Float64List s, double hz, int from, int length) {
  var re = 0.0, im = 0.0;
  for (var i = from; i < from + length; i++) {
    final a = 2 * math.pi * hz * i / ClickSound.sampleRate;
    re += s[i] * math.cos(a);
    im += s[i] * math.sin(a);
  }
  return re * re + im * im;
}

/// The piano's chords of a progression in C, as Harmony plays them.
List<PianoChord> _chords(Progression p) => [
  for (final step in p.steps)
    [
      48 + step.offset,
      ...[
        for (final s in step.quality.semitones)
          60 + (step.offset + s - 60) % 12,
      ]..sort(),
    ],
];

void main() {
  final blues = _chords(Progression.blues);
  const four = TimeSignature.fourFour;

  group('the walking line', () {
    test('a note a beat, the root on the "one", within the range', () {
      final line = WalkingBass.line(blues, four);
      for (var bar = 0; bar < blues.length; bar++) {
        final notes = [
          for (final n in line)
            if (n.at >= bar * 4 && n.at < bar * 4 + 4) n,
        ];
        // The four beats, and the fills between them at most.
        for (var beat = 0; beat < 4; beat++) {
          expect(
            notes.where((n) => n.at == bar * 4 + beat),
            hasLength(1),
            reason: 'bar $bar, beat $beat',
          );
        }
        expect(notes.first.midi % 12, blues[bar].first % 12, reason: '$bar');
      }
      for (final n in line) {
        expect(n.midi, inInclusiveRange(WalkingBass.low, WalkingBass.high));
      }
    });

    test('leads into the next chord: its last note a step or a fifth away', () {
      final line = WalkingBass.line(blues, four);
      for (var bar = 0; bar < blues.length; bar++) {
        final next = line.firstWhere(
          (n) => n.at == ((bar + 1) % blues.length) * 4,
        );
        final last = line.lastWhere((n) => n.at < bar * 4 + 4);
        final gap = (next.midi - last.midi).abs();
        expect(gap, anyOf(1, 2, 5, 7), reason: 'bar $bar');
      }
    });

    test('goes somewhere: not the same pattern twice running', () {
      final line = WalkingBass.line(blues, four);
      final bars = [
        for (var bar = 0; bar < blues.length; bar++)
          [
            for (final n in line)
              if (n.at >= bar * 4 && n.at < bar * 4 + 4 && n.at % 1 == 0)
                n.midi - blues[bar].first % 12,
          ],
      ];
      var repeats = 0;
      for (var i = 1; i < bars.length; i++) {
        if (bars[i].toString() == bars[i - 1].toString()) repeats++;
      }
      expect(repeats, lessThan(2));
    });

    test('is the same every time, for the same chords', () {
      expect(
        WalkingBass.line(blues, four).toString(),
        WalkingBass.line(blues, four).toString(),
      );
    });

    test('fills mostly at the end of a four-bar phrase, and only a few', () {
      final line = WalkingBass.line(blues, four);
      final fills = line.where((n) => n.at % 1 != 0).length;
      expect(fills, lessThan(blues.length));
    });

    test('walks in every time signature, on the beats felt', () {
      expect(WalkingBass.beatsOf(TimeSignature.sixEight), [0, 3]);
      expect(WalkingBass.beatsOf(TimeSignature.sevenEight), [0, 2, 4]);
      expect(WalkingBass.beatsOf(TimeSignature.threeFour), [0, 1, 2]);
      expect(WalkingBass.beatsOf(TimeSignature.oneOne), [0]);
      for (final s in TimeSignature.all) {
        final line = WalkingBass.line(blues, s);
        final beats = WalkingBass.beatsOf(s);
        for (var bar = 0; bar < blues.length; bar++) {
          final first = line.firstWhere((n) => n.at == bar * s.beats);
          expect(first.midi % 12, blues[bar].first % 12, reason: '$s $bar');
        }
        expect(
          line.where((n) => n.at % 1 == 0).length,
          blues.length * beats.length,
          reason: '$s',
        );
        for (final n in line) {
          expect(n.at + n.length, lessThanOrEqualTo(blues.length * s.beats));
        }
      }
    });

    test('takes turns between the takes of a recording', () {
      final line = WalkingBass.line(blues, four);
      final seen = <(int, int), int>{};
      for (final n in line) {
        final key = (BassSamples.rootFor(n.midi), n.layer);
        expect(n.take, isNot(seen[key]), reason: '$n');
        seen[key] = n.take;
      }
    });
  });

  group('the comping', () {
    test('short chords above the root, the Charleston on each phrase', () {
      final comp = WalkingBass.comping(blues, four);
      for (final c in comp) {
        for (final m in c.notes) {
          expect(m, greaterThanOrEqualTo(60));
        }
        expect(c.length, lessThan(2.3));
      }
      for (final bar in [0, 4, 8]) {
        final chords = comp.where((c) => c.at >= bar * 4 && c.at < bar * 4 + 4);
        expect(chords.map((c) => c.at - bar * 4), [
          0,
          closeTo(1 + 2 / 3, 1e-9),
        ]);
      }
    });
  });

  group('the walking loop', () {
    final bass = _sines();
    final piano = PianoSamples.mono({
      for (final m in PianoSamples.roots)
        m: Float32List(PianoSamples.sampleRate),
    });
    final samples = PianoSamples(piano.notes, bass: bass);

    test('the double bass plays the line, in tune', () {
      final loop = PianoSound.loop(
        samples: samples,
        chords: blues,
        style: PianoStyle.walking,
        bpm: 60,
        signature: four,
      );
      const beat = ClickSound.sampleRate;
      expect(loop.length, beat * 4 * blues.length);
      final line = WalkingBass.line(blues, four);
      // Each beat of the first bar: its own note, not a quarter tone off.
      for (final n in line.where((n) => n.at < 4 && n.at % 1 == 0)) {
        final from = (n.at * beat).round() + beat ~/ 10;
        const window = 24000;
        final right = _power(loop, _hz(n.midi), from, window);
        final off = _power(
          loop,
          _hz(n.midi) * math.pow(2, 0.5 / 12),
          from,
          window,
        );
        expect(right, greaterThan(off * 4), reason: '$n');
      }
    });

    test('started from any bar, it plays what the progression plays there '
        '(RF-ARM-20): the fills close its own phrases', () {
      // The II–V–I: | D−7 | G7 | CΔ7 | CΔ7 |, the fill under its last bar.
      final twoFiveOne = _chords(Progression.twoFiveOne);
      const bpm = 240;
      Float64List loop(int phase) => PianoSound.loop(
        samples: samples,
        chords: twoFiveOne,
        style: PianoStyle.walking,
        bpm: bpm,
        signature: four,
        phase: phase,
      );
      final top = loop(0);
      final bar = top.length ~/ twoFiveOne.length;
      for (var phase = 1; phase < twoFiveOne.length; phase++) {
        final from = loop(phase);
        expect(from.length, top.length);
        // The loop heard from bar [phase]: the first one turned round.
        var worst = 0.0;
        for (var i = 0; i < from.length; i++) {
          final d = (from[i] - top[(i + phase * bar) % top.length]).abs();
          if (d > worst) worst = d;
        }
        expect(worst, lessThan(1e-4), reason: 'from bar ${phase + 1}');
      }
    });

    test('a single chord is walked over four bars', () {
      expect(
        PianoSound.barsOf(
          const [
            [48, 64, 67],
          ],
          PianoStyle.walking,
          four,
        ),
        hasLength(4),
      );
    });

    test('without the double bass, the piano comps alone', () {
      final loop = PianoSound.loop(
        samples: PianoSamples.mono({
          for (final m in PianoSamples.roots)
            m: Float32List.fromList([
              for (var i = 0; i < PianoSamples.sampleRate; i++)
                0.5 *
                    math.sin(
                      2 * math.pi * _hz(m) * i / PianoSamples.sampleRate,
                    ),
            ]),
        }),
        chords: blues,
        style: PianoStyle.walking,
        bpm: 120,
        signature: four,
      );
      expect(loop.any((v) => v != 0), isTrue);
    });
  });

  group('the recordings', () {
    test('every take of the double bass is shipped, and they stay small', () {
      var bytes = 0;
      for (final (root, layer, take) in BassSamples.all) {
        final file = File(BassSamples.assetOf(root, layer, take));
        expect(file.existsSync(), isTrue, reason: file.path);
        bytes += file.lengthSync();
        expect(
          BassSamples.tuning[root]![layer],
          hasLength(greaterThanOrEqualTo(take)),
        );
      }
      expect(bytes, lessThan(4 * 1024 * 1024));
    });

    test('the line never needs a note the recordings do not cover', () {
      for (var m = WalkingBass.low; m <= WalkingBass.high; m++) {
        expect((BassSamples.rootFor(m) - m).abs(), lessThanOrEqualTo(1));
      }
    });
  });

  group('Harmony', () {
    test('the walking bass plays the double bass, got ready ahead', () async {
      final tone = SilentToneOutput();
      final piano = SilentPianoOutput();
      final harmony = HarmonyController(tone, piano: piano);
      harmony.setVoicing(HarmonyVoicing.progression);
      harmony.setStyle(HarmonyStyle.walking);
      harmony.preparePiano();
      await Future<void>.delayed(Duration.zero);
      expect(piano.preparedBass, isTrue);
      await harmony.tapNote(0);
      expect(piano.style, PianoStyle.walking);
      harmony.dispose();
    });

    test('a progression started from a later bar is mixed as written, and '
        'heard from that bar (RF-ARM-20)', () async {
      final piano = SilentPianoOutput();
      final harmony = HarmonyController(SilentToneOutput(), piano: piano);
      harmony.setVoicing(HarmonyVoicing.progression);
      harmony.setStyle(HarmonyStyle.walking);
      harmony.setProgression(Progression.blues);
      await harmony.tapNote(5);
      final fromTheTop = piano.chords;
      expect(piano.phase, 0);
      harmony.setStartBar(4);
      await Future<void>.delayed(Duration.zero);
      await harmony.stop();
      await harmony.tapNote(5);
      expect(piano.chords, fromTheTop);
      expect(piano.phase, 4);
      expect(harmony.step, 4);
      harmony.dispose();
    });

    test('playing, the bar it started from can be gone back to, on the '
        'next bar line (RF-ARM-20)', () {
      fakeAsync((async) {
        final piano = SilentPianoOutput();
        final harmony = HarmonyController(SilentToneOutput(), piano: piano);
        harmony
          ..setVoicing(HarmonyVoicing.progression)
          ..setStyle(HarmonyStyle.walking)
          ..setProgression(Progression.blues)
          ..setStartBar(1);
        harmony.start();
        async.elapse(const Duration(milliseconds: 500));
        final plays = piano.plays;
        // Later in the blues, bar 2 again: the loop goes back to it.
        harmony.goToBar(1);
        async.flushMicrotasks();
        expect(piano.plays, plays + 1);
        expect(piano.letDown, isFalse);
        expect(piano.handOver, isTrue);
        expect(piano.phase, 1);
        expect(harmony.step, 1);
        harmony.stop();
        harmony.dispose();
      });
    });

    test('going to another bar, the bar heard stays lit until the bar '
        'line, and the one coming is known (RF-ARM-20)', () {
      fakeAsync((async) {
        final piano = SilentPianoOutput();
        final harmony = HarmonyController(SilentToneOutput(), piano: piano);
        harmony
          ..setVoicing(HarmonyVoicing.progression)
          ..setStyle(HarmonyStyle.walking)
          ..setProgression(Progression.oneSixFourFive)
          ..setStartBar(2); // IV
        harmony.start();
        async.elapse(const Duration(milliseconds: 500));
        expect(harmony.leavingBar, isNull);
        harmony.goToBar(0);
        async.flushMicrotasks();
        // F still sounds: what is heard is F, what comes is C.
        expect(harmony.leavingBar, 2);
        expect(harmony.heardChord, harmony.barChord(2));
        expect(harmony.heardRoot, harmony.barChord(2).root);
        expect(harmony.currentChord, harmony.barChord(0));
        expect(harmony.step, 0);
        // Past the bar line, C is heard.
        async.elapse(const Duration(seconds: 2));
        expect(harmony.leavingBar, isNull);
        expect(harmony.heardChord, harmony.barChord(0));
        harmony.stop();
        harmony.dispose();
      });
    });

    test('a new style comes in on the next bar of the progression, not on '
        'its first; the bar chosen to start from stays', () {
      fakeAsync((async) {
        final piano = SilentPianoOutput();
        final harmony = HarmonyController(SilentToneOutput(), piano: piano);
        harmony
          ..setVoicing(HarmonyVoicing.progression)
          ..setStyle(HarmonyStyle.beat)
          ..setProgression(Progression.blues)
          ..setStartBar(1);
        harmony.start();
        // Halfway through bar 6 (80 BPM in 4/4: three seconds a bar).
        while (harmony.step != 5) {
          async.elapse(const Duration(milliseconds: 50));
        }
        async.elapse(const Duration(milliseconds: 1500));
        // The loop's own bar line comes in a second and a half.
        piano.handOverWait = const Duration(milliseconds: 1500);
        harmony.setStyle(HarmonyStyle.walking);
        async.flushMicrotasks();
        expect(piano.style, PianoStyle.walking);
        expect(piano.handOver, isTrue);
        // The same blues carried on: not let down before the bar line.
        expect(piano.letDown, isFalse);
        // Bar 6 still heard, bar 7 coming, in the new style.
        expect(harmony.leavingBar, 5);
        expect(harmony.step, 6);
        expect(piano.phase, 6);
        expect(harmony.music.startBar, 1);
        async.elapse(const Duration(seconds: 2));
        expect(harmony.leavingBar, isNull);
        expect(harmony.step, 6);
        // Another key is a new tune: let down to the bar line.
        harmony.setPitchClass(2);
        async.flushMicrotasks();
        expect(piano.letDown, isTrue);
        async.elapse(const Duration(seconds: 2));
        // Stopped and started again: from the bar chosen.
        harmony.stop();
        harmony.start();
        async.flushMicrotasks();
        expect(harmony.step, 1);
        expect(piano.phase, 1);
        harmony.stop();
        harmony.dispose();
      });
    });

    test('a new style asked for late in a bar: the bar heard moves on with '
        'the old loop while it waits, and a second style keeps the bar it '
        'comes in on', () {
      fakeAsync((async) {
        final piano = SilentPianoOutput();
        final harmony = HarmonyController(SilentToneOutput(), piano: piano);
        harmony
          ..setVoicing(HarmonyVoicing.progression)
          ..setStyle(HarmonyStyle.beat)
          ..setProgression(Progression.blues)
          ..setStartBar(1);
        harmony.start();
        while (harmony.step != 5) {
          async.elapse(const Duration(milliseconds: 50));
        }
        // On the last beat of bar 6: the bar line after the next.
        async.elapse(const Duration(milliseconds: 2900));
        piano.handOverWait = const Duration(milliseconds: 3100);
        harmony.setStyle(HarmonyStyle.walking);
        async.flushMicrotasks();
        expect(harmony.leavingBar, 5);
        // A new style is not a bar touched: nothing shown as coming.
        expect(harmony.goingToBar, isFalse);
        expect(harmony.step, 7);
        expect(piano.phase, 7);
        // The old loop goes into bar 7, and so does the bar shown.
        async.elapse(const Duration(milliseconds: 300));
        expect(harmony.leavingBar, 6);
        // Another style meanwhile: the same bar line (as the player
        // answers, the rest of the wait), the same bar.
        piano.handOverWait = const Duration(milliseconds: 2800);
        harmony.setStyle(HarmonyStyle.arpeggio);
        async.flushMicrotasks();
        expect(piano.style, PianoStyle.arpeggio);
        expect(piano.phase, 7);
        expect(harmony.step, 7);
        expect(harmony.leavingBar, 6);
        async.elapse(const Duration(seconds: 3));
        expect(harmony.leavingBar, isNull);
        expect(harmony.step, 7);
        // A bar touched is shown as coming.
        harmony.goToBar(2);
        async.flushMicrotasks();
        expect(harmony.goingToBar, isTrue);
        harmony.stop();
        harmony.dispose();
      });
    });

    test('the continuous tone chosen while a progression plays, then Stop '
        'before the bar line: the choice is kept', () {
      fakeAsync((async) {
        final piano = SilentPianoOutput();
        final harmony = HarmonyController(SilentToneOutput(), piano: piano);
        harmony
          ..setVoicing(HarmonyVoicing.progression)
          ..setProgression(Progression.blues);
        harmony.start();
        async.elapse(const Duration(milliseconds: 500));
        harmony.setContinuous(true);
        expect(harmony.usesPiano, isTrue);
        harmony.stop();
        async.flushMicrotasks();
        expect(harmony.continuous, isTrue);
        expect(harmony.setup.continuous, isTrue);
        expect(harmony.usesPiano, isFalse);
        harmony.dispose();
      });
    });

    test('the continuous tone, chosen while a progression plays, comes in on '
        'the next bar line and carries the progression on; the piano back '
        'the same way', () {
      fakeAsync((async) {
        final piano = SilentPianoOutput();
        final tone = SilentToneOutput();
        final harmony = HarmonyController(tone, piano: piano);
        harmony
          ..setVoicing(HarmonyVoicing.progression)
          ..setStyle(HarmonyStyle.beat)
          ..setProgression(Progression.blues)
          ..setStartBar(1);
        harmony.start();
        while (harmony.step != 5) {
          async.elapse(const Duration(milliseconds: 50));
        }
        async.elapse(const Duration(milliseconds: 1500));
        harmony.setContinuous(true);
        async.flushMicrotasks();
        // Chosen, still the piano till the bar line.
        expect(harmony.continuous, isTrue);
        expect(harmony.usesPiano, isTrue);
        expect(harmony.step, 5);
        async.elapse(const Duration(milliseconds: 1600));
        expect(harmony.usesPiano, isFalse);
        expect(harmony.step, 6);
        expect(harmony.music.startBar, 1);
        // A style picked meanwhile waits for the piano.
        harmony.setStyle(HarmonyStyle.walking);
        expect(harmony.step, 6);
        expect(harmony.usesPiano, isFalse);
        async.elapse(const Duration(milliseconds: 1500));
        harmony.setContinuous(false);
        async.flushMicrotasks();
        expect(harmony.usesPiano, isFalse);
        async.elapse(const Duration(milliseconds: 1600));
        expect(harmony.usesPiano, isTrue);
        expect(piano.style, PianoStyle.walking);
        expect(piano.phase, 7);
        expect(harmony.step, 7);
        expect(harmony.music.startBar, 1);
        harmony.stop();
        harmony.dispose();
      });
    });

    group('example songs', () {
      ExampleSong song(String title) =>
          exampleSongs.singleWhere((s) => s.title == title);
      late HarmonyController harmony;
      late MetronomeController metronome;
      setUp(() {
        harmony = HarmonyController(
          SilentToneOutput(),
          piano: SilentPianoOutput(),
        );
        metronome = MetronomeController(SilentClickOutput());
      });
      tearDown(() {
        harmony.dispose();
        metronome.dispose();
      });
      void apply(String title) =>
          applySong(song(title), harmony: harmony, metronome: metronome);

      test('each song sets its style: the jazz standards walked, the bossa '
          'and the Canon arpeggiated, the slow anthem held, the rest on every '
          'beat', () {
        expect(
          {for (final s in exampleSongs) s.title: s.style},
          {
            'Stand by Me': HarmonyStyle.beat,
            'With or Without You': HarmonyStyle.held,
            'Canon in D': HarmonyStyle.arpeggio,
            'Hey Jude': HarmonyStyle.beat,
            'Hit the Road Jack': HarmonyStyle.beat,
            'Sweet Home Chicago': HarmonyStyle.beat,
            'Mr. P.C.': HarmonyStyle.walking,
            "Billie's Bounce": HarmonyStyle.walking,
            'Tune Up': HarmonyStyle.walking,
            'Blue Bossa': HarmonyStyle.arpeggio,
            'I Got Rhythm': HarmonyStyle.walking,
            'Autumn Leaves': HarmonyStyle.walking,
            'Fly Me to the Moon': HarmonyStyle.walking,
          },
        );
      });

      test('the Canon has a beat for every note of its chords: in 2/4 the '
          'arpeggio left some without their third', () {
        apply('Canon in D');
        expect(harmony.style, HarmonyStyle.arpeggio);
        for (final chord in harmony.music.pianoChords) {
          expect(metronome.signature.beats, greaterThanOrEqualTo(chord.length));
        }
      });

      test('a song is a preset: its style and tempo, whatever was set', () {
        harmony.setStyle(HarmonyStyle.arpeggio);
        metronome.setBpm(60);
        apply('Tune Up');
        expect(harmony.style, HarmonyStyle.walking);
        expect(metronome.bpm, 120);
        apply('Stand by Me');
        expect(harmony.style, HarmonyStyle.beat);
        expect(metronome.bpm, 118);
        // A style chosen afterwards is the player's, until the next song.
        harmony.setStyle(HarmonyStyle.held);
        apply('Blue Bossa');
        expect(harmony.style, HarmonyStyle.arpeggio);
      });

      test('I Got Rhythm is Rhythm changes in B♭, two chords a bar in '
          '4/4 (RF-ARM-21)', () {
        metronome.setSignature(TimeSignature.threeFour);
        apply('I Got Rhythm');
        expect(harmony.music.note.pitchClass, 10);
        expect(harmony.music.progression, Progression.rhythmChanges);
        expect(harmony.style, HarmonyStyle.walking);
        expect(metronome.signature, TimeSignature.fourFour);
        expect(metronome.bpm, 120);
      });

      test('in 2/4 the walking bass plays two notes a chord, the root '
          'on the one', () {
        final chords = _chords(Progression.oneSixTwoFive);
        final line = WalkingBass.line(chords, TimeSignature.twoFour);
        for (var bar = 0; bar < chords.length; bar++) {
          final notes = [
            for (final n in line)
              if (n.at >= bar * 2 && n.at < bar * 2 + 2) n,
          ];
          for (var beat = 0; beat < 2; beat++) {
            expect(
              notes.where((n) => n.at == bar * 2 + beat),
              hasLength(1),
              reason: 'bar $bar, beat $beat',
            );
          }
          expect(notes.first.midi % 12, chords[bar].first % 12);
        }
        for (final n in line) {
          expect(n.midi, inInclusiveRange(WalkingBass.low, WalkingBass.high));
        }
      });

      test('a song brings the piano back from the held tone', () {
        harmony.setContinuous(true);
        apply('Autumn Leaves');
        expect(harmony.continuous, isFalse);
        expect(harmony.usesPiano, isTrue);
        expect(harmony.style, HarmonyStyle.walking);
      });

      test('the double bass can be got ready before a song', () async {
        final piano = SilentPianoOutput();
        final d = HarmonyController(SilentToneOutput(), piano: piano);
        d.prepareBass();
        await Future<void>.delayed(Duration.zero);
        expect(piano.preparedBass, isTrue);
        d.dispose();
      });
    });
  });
}
