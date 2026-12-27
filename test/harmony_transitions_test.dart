// How Harmony moves from one sound to the next: what waits for a bar line,
// what happens at once, and what the screen shows meanwhile. On a
// controlled clock (fake_async): no real-time waits.
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/loop_transport.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/metronome/time_signature.dart';

/// A metronome held still: bars of [barLength], and, when [barPhase] is
/// set, a bar line [barPhase] of a bar ago.
class _Clock extends ChangeNotifier implements BarClock {
  @override
  Duration barLength = const Duration(milliseconds: 400);
  @override
  double? barPhase;
  @override
  int get soundingBpm => 600;
  @override
  TimeSignature signature = TimeSignature.fourFour;
}

/// A piano whose loop, once [gate] is set, is only scheduled when the gate
/// opens (a loop still being mixed); a loop started from the top picks up
/// at [startPosition] when set.
class _Piano extends SilentPianoOutput {
  Completer<void>? gate;
  Duration? startPosition;

  @override
  Future<LoopStart> play({
    required List<PianoChord> chords,
    required PianoStyle style,
    required int bpm,
    required TimeSignature signature,
    required double a4,
    required double volume,
    int phase = 0,
    List<PianoChord?> secondHalves = const [],
    bool fromTheTop = false,
    bool onTheBeat = false,
    bool patient = false,
    bool handOver = false,
    int Function(int bars)? landsOn,
  }) async {
    final started = await super.play(
      chords: chords,
      style: style,
      bpm: bpm,
      signature: signature,
      a4: a4,
      volume: volume,
      phase: phase,
      secondHalves: secondHalves,
      fromTheTop: fromTheTop,
      onTheBeat: onTheBeat,
      patient: patient,
      handOver: handOver,
      landsOn: landsOn,
    );
    final wait = gate;
    if (wait != null) await wait.future;
    final at = startPosition;
    if (at != null && !handOver) return (position: at, delay: Duration.zero);
    return started;
  }
}

/// I, then a bar of two chords (ii and V), then I again.
final _twoChordGiro = Giro(
  const [
    GiroChord(0, 0, ChordQuality.major),
    GiroChord(1, 2, ChordQuality.minor7),
    GiroChord(0, 0, ChordQuality.major),
  ],
  secondHalves: const [null, GiroChord(4, 7, ChordQuality.dominant), null],
);

void main() {
  test('a change made before the first chord is heard replaces the loop '
      'at once, with no hand-over at a bar line', () {
    fakeAsync((async) {
      final piano = _Piano()..gate = Completer<void>();
      final harmony = HarmonyController(
        SilentToneOutput(),
        piano: piano,
        clock: _Clock(),
      )..setVoicing(HarmonyVoicing.progression);
      harmony.start();
      async.flushMicrotasks();
      expect(harmony.isStarting, isTrue);
      // Still being mixed: a new progression is simply what starts.
      harmony.setProgression(Progression.blues);
      async.flushMicrotasks();
      expect(piano.handOvers, 0);
      piano.gate!.complete();
      piano.gate = null;
      async.flushMicrotasks();
      expect(piano.handOver, isFalse);
      expect(piano.patient, isFalse);
      harmony.dispose();
    });
  });

  test('the held tone does not cut short a chord just begun: a bar line '
      'less than 150 ms away is skipped for the next one', () {
    fakeAsync((async) {
      final clock = _Clock()
        ..barLength = const Duration(seconds: 1)
        // The metronome's bar line comes in 50 ms.
        ..barPhase = 0.95;
      final harmony = HarmonyController(SilentToneOutput(), clock: clock)
        ..setVoicing(HarmonyVoicing.progression);
      harmony.start();
      async.flushMicrotasks();
      expect(harmony.step, 0);
      async.elapse(const Duration(milliseconds: 100));
      expect(harmony.step, 0);
      // The next bar line, a bar after the skipped one.
      async.elapse(const Duration(milliseconds: 960));
      expect(harmony.step, 1);
      harmony.dispose();
    });
  });

  test('a bar timer that fires a little before the bar line as the loop '
      'hears it still moves the chord shown on', () {
    fakeAsync((async) {
      final clock = _Clock();
      final harmony = HarmonyController(
        SilentToneOutput(),
        piano: _Piano(),
        clock: clock,
      )..setVoicing(HarmonyVoicing.progression);
      harmony.start();
      async.flushMicrotasks();
      expect(harmony.step, 0);
      // The loop's bars turn out 10 ms longer than the timer reckoned: it
      // fires 10 ms before the loop's bar line, as a real timer may.
      clock.barLength = const Duration(milliseconds: 410);
      async.elapse(const Duration(milliseconds: 400));
      expect(harmony.step, 1);
      harmony.dispose();
    });
  });

  test('the tone chosen while a progression plays comes in on the bar '
      'line, not at the change of chord inside a bar of two', () {
    fakeAsync((async) {
      final piano = _Piano();
      final tone = SilentToneOutput();
      final harmony = HarmonyController(tone, piano: piano, clock: _Clock())
        ..setVoicing(HarmonyVoicing.progression)
        ..setGiro(_twoChordGiro)
        ..setStartBar(1);
      harmony.start();
      async.flushMicrotasks();
      expect(harmony.step, 1);
      harmony.setContinuous(true);
      // Past the change of chord in the middle of bar 2: still the piano.
      async.elapse(const Duration(milliseconds: 250));
      expect(harmony.half, 1);
      expect(tone.frequencies, isEmpty);
      // At the bar line, the tone.
      async.elapse(const Duration(milliseconds: 200));
      expect(tone.frequencies, isNotEmpty);
      harmony.dispose();
    });
  });

  test('the tone chosen while a change waits for its bar line comes in at '
      'once', () {
    fakeAsync((async) {
      final piano = _Piano();
      final harmony = HarmonyController(
        SilentToneOutput(),
        piano: piano,
        clock: _Clock(),
      )..setVoicing(HarmonyVoicing.progression);
      harmony.start();
      async.flushMicrotasks();
      async.elapse(const Duration(milliseconds: 100));
      // A new style waits for its bar line, its loop still being mixed.
      piano.gate = Completer<void>();
      harmony.setStyle(HarmonyStyle.held);
      async.flushMicrotasks();
      expect(piano.handOvers, 1);
      harmony.setContinuous(true);
      expect(harmony.usesPiano, isFalse);
      piano.gate!.complete();
      piano.gate = null;
      async.flushMicrotasks();
      harmony.dispose();
    });
  });

  test('a chord changed while the progression plays comes in on the next bar '
      'line, on the bar that follows; so do fewer bars', () {
    fakeAsync((async) {
      final piano = _Piano()..handOverWait = const Duration(milliseconds: 300);
      final harmony =
          HarmonyController(SilentToneOutput(), piano: piano, clock: _Clock())
            ..setGiro(Progression.blues.giro)
            ..setVoicing(HarmonyVoicing.progression)
            ..setStartBar(3);
      harmony.start();
      async.flushMicrotasks();
      // 100 ms into the second bar played, the fifth of the blues.
      async.elapse(const Duration(milliseconds: 500));
      expect(harmony.step, 4);
      const six = GiroChord(5, 9, ChordQuality.minor);
      final blues = Progression.blues.giro;
      harmony.editGiro(Giro([...blues.bars]..[5] = six));
      async.flushMicrotasks();
      expect(piano.handOvers, 1);
      expect(harmony.leavingBar, 4, reason: 'the bar still heard');
      async.elapse(const Duration(milliseconds: 350));
      expect(harmony.leavingBar, isNull);
      expect(harmony.step, 5);
      expect(harmony.currentChord?.quality, ChordQuality.minor);
      expect(harmony.music.startBar, 3, reason: 'the bar chosen stays');
      // 350 ms into the sixth bar: of four bars, the next is the third.
      async.elapse(const Duration(milliseconds: 50));
      harmony.editGiro(Giro(blues.bars.sublist(0, 4)));
      async
        ..flushMicrotasks()
        ..elapse(const Duration(milliseconds: 350));
      expect(harmony.step, 2);
      expect(harmony.isPlaying, isTrue);
      harmony.dispose();
    });
  });

  test('a change called off before its bar line (a key changed and '
      'changed back) leaves the chord shown where the loop is', () {
    fakeAsync((async) {
      final piano = _Piano();
      final harmony = HarmonyController(
        SilentToneOutput(),
        piano: piano,
        clock: _Clock(),
      )..setVoicing(HarmonyVoicing.progression);
      harmony.start();
      async.flushMicrotasks();
      // Into the third bar.
      async.elapse(const Duration(milliseconds: 900));
      expect(harmony.step, 2);
      final key = harmony.music.pitchClass;
      harmony
        ..setPitchClass((key + 2) % 12)
        ..setPitchClass(key);
      async.flushMicrotasks();
      expect(piano.handOversCancelled, 1);
      expect(harmony.step, 2);
      harmony.dispose();
    });
  });
}
