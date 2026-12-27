import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/loop_transport.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/metronome/metronome_controller.dart';
import 'package:low_end/features/metronome/time_signature.dart';

/// RF-ARM-15 (a change of what the piano plays fades the old loop to its
/// bar line, where the new one comes in) and RF-MET-08 (the sound takes a
/// new tempo once the finger rests).
void main() {
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 50));

  group('Harmony hands over at the bar line', () {
    late SilentPianoOutput piano;
    late MetronomeController metronome;
    late HarmonyController harmony;

    setUp(() async {
      piano = SilentPianoOutput();
      metronome = MetronomeController(SilentClickOutput());
      harmony = HarmonyController(
        SilentToneOutput(),
        piano: piano,
        clock: metronome,
      );
      harmony
        ..setVoicing(HarmonyVoicing.progression)
        ..setProgression(Progression.oneSixFourFive);
      await harmony.start();
      await settle();
      expect(harmony.isStarting, isFalse);
    });

    tearDown(() async {
      await harmony.stop();
      harmony.dispose();
      metronome.dispose();
    });

    test('a new progression waits for the bar line, beats counted', () async {
      final plays = piano.plays;
      harmony.setProgression(Progression.blues);
      expect(harmony.music.progression, Progression.blues);
      await settle();
      expect(piano.handOvers, 1);
      expect(piano.handOver, isTrue);
      expect(piano.plays, plays + 1);
      // The old loop goes on meanwhile: nothing stopped, nothing to wait for.
      expect(harmony.isPlaying, isTrue);
      expect(harmony.isStarting, isFalse);
      // One second at 80 in 4/4: two beats of 0.75 s to go.
      expect(harmony.beatsLeft, 2);
    });

    test('several changes at once are one hand-over', () async {
      final plays = piano.plays;
      harmony.applyAll(() {
        harmony
          ..setPitchClass(2)
          ..setProgression(Progression.blues)
          ..setStyle(HarmonyStyle.walking);
      });
      await settle();
      expect(piano.handOvers, 1);
      expect(piano.plays, plays + 1);
    });

    test('changes one after the other share the bar line', () async {
      harmony.setProgression(Progression.blues);
      harmony.setStyle(HarmonyStyle.arpeggio);
      await settle();
      expect(piano.handOvers, 1);
    });

    test('changed and changed back, the loop goes on as it was', () async {
      final plays = piano.plays;
      harmony
        ..setProgression(Progression.blues)
        ..setProgression(Progression.oneSixFourFive);
      await settle();
      // Compared with what plays (step 3): nothing to mix, the fade undone.
      expect(piano.handOvers, 1);
      expect(piano.handOversCancelled, 1);
      expect(piano.plays, plays);
      expect(harmony.beatsLeft, isNull);
      expect(harmony.isPlaying, isTrue);
    });

    test('a chord in Chord mode still changes on the beat', () async {
      harmony.setVoicing(HarmonyVoicing.chord);
      await settle();
      final handOvers = piano.handOvers;
      harmony.setChord(ChordQuality.minor);
      await settle();
      expect(piano.handOvers, handOvers);
      expect(piano.handOver, isFalse);
    });
  });

  group('Harmony when requests overlap', () {
    late _GatedPiano piano;
    late MetronomeController metronome;
    late HarmonyController harmony;

    setUp(() async {
      piano = _GatedPiano();
      metronome = MetronomeController(SilentClickOutput());
      harmony = HarmonyController(
        SilentToneOutput(),
        piano: piano,
        clock: metronome,
      );
      harmony
        ..setVoicing(HarmonyVoicing.progression)
        ..setProgression(Progression.oneSixFourFive);
      await harmony.start();
      await settle();
    });

    tearDown(() async {
      piano.open();
      await harmony.stop();
      harmony.dispose();
      metronome.dispose();
    });

    test('a failure during a hand-over leaves no wait behind', () async {
      piano.failNext = true;
      harmony.setProgression(Progression.blues);
      await settle();
      expect(harmony.audioFailed, isTrue);
      expect(harmony.isPlaying, isFalse);
      expect(harmony.showsWait, isFalse);
      await harmony.start();
      await settle();
      expect(harmony.isPlaying, isTrue);
      expect(harmony.showsWait, isFalse);
      expect(harmony.beatsLeft, isNull);
    });

    test('the continuous tone during a hand-over shows no wait', () async {
      piano.close();
      metronome.setBpm(100);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      harmony.setStyle(HarmonyStyle.arpeggio);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      harmony.setContinuous(true);
      piano.open();
      await settle();
      expect(harmony.continuous, isTrue);
      expect(harmony.isPlaying, isTrue);
      expect(harmony.showsWait, isFalse);
      expect(harmony.beatsLeft, isNull);
    });

    test('stopped while the first chord is mixed, no loop starts', () async {
      await harmony.stop();
      await settle();
      final plays = piano.plays;
      piano.close();
      final started = harmony.start();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final stopped = harmony.stop();
      piano.open();
      await Future.wait([started, stopped]);
      await settle();
      expect(piano.plays, plays);
      expect(piano.chords, isNull);
      expect(harmony.isPlaying, isFalse);
      expect(harmony.audioFailed, isFalse);
    });

    test('start, stop and start while the first chord is mixed: one '
        'start heard', () async {
      await harmony.stop();
      await settle();
      final plays = piano.plays;
      piano.close();
      final first = harmony.start();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final stopped = harmony.stop();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final again = harmony.start();
      piano.open();
      await Future.wait([first, stopped, again]);
      await settle();
      expect(piano.plays, plays + 1);
      expect(piano.fromTheTop, isTrue);
      expect(harmony.isPlaying, isTrue);
      expect(harmony.isStarting, isFalse);
      expect(harmony.audioFailed, isFalse);
    });
  });

  // Each test below catches a slip that once passed every test (the
  // mutation check of 28/11 and 8/12): the line it guards is named.
  group('Harmony hand-overs, stricter:', () {
    late _GatedPiano piano;
    late MetronomeController metronome;
    late HarmonyController harmony;

    setUp(() async {
      piano = _GatedPiano();
      metronome = MetronomeController(SilentClickOutput());
      harmony = HarmonyController(
        SilentToneOutput(),
        piano: piano,
        clock: metronome,
      );
      harmony
        ..setVoicing(HarmonyVoicing.progression)
        ..setProgression(Progression.oneSixFourFive);
      await harmony.start();
      await settle();
    });

    tearDown(() async {
      piano.open();
      await harmony.stop();
      harmony.dispose();
      metronome.dispose();
    });

    test('a new key while a new style waits for its bar line is a new tune: '
        'the old loop is let down after all', () async {
      piano.close();
      harmony.setStyle(HarmonyStyle.walking);
      await settle();
      // The same progression in another feel: not let down.
      expect(piano.letDown, isFalse);
      harmony.setPitchClass(2);
      await settle();
      expect(piano.letDown, isTrue);
      // On the same bar line.
      expect(piano.handOvers, 1);
    });

    test('a new progression while another bar of it waits for its bar line '
        'is a new tune too', () async {
      piano.close();
      harmony.goToBar(2);
      await settle();
      expect(piano.letDown, isFalse);
      harmony.setProgression(Progression.blues);
      await settle();
      expect(piano.letDown, isTrue);
      piano.open();
      await settle();
      expect(piano.phase, 0);
    });

    test(
      'a second style while the first is still mixed comes in on the '
      'same bar of the progression, not on the bar it started from',
      () async {
        // The bar line two seconds on is in the second bar.
        piano.handOverWait = const Duration(seconds: 2);
        piano.close();
        harmony.setStyle(HarmonyStyle.walking);
        await settle();
        harmony.setStyle(HarmonyStyle.arpeggio);
        piano.open();
        await settle();
        expect(piano.style, PianoStyle.arpeggio);
        expect(piano.phase, 1);
      },
    );

    test('a song chosen while playing is a new tune: the old loop is let '
        'down, even in a style that carries on', () async {
      piano.close();
      harmony.applyAll(() {
        harmony.setStyle(HarmonyStyle.walking);
        harmony.setProgression(Progression.blues);
      });
      await settle();
      expect(piano.letDown, isTrue);
      expect(piano.handOvers, 1);
      piano.open();
      await settle();
      expect(piano.phase, 0);
      // Awaited by the player: mixed a slice at a time.
      expect(piano.patient, isTrue);
    });

    test(
      'a new style while a new key waits keeps the old loop let down',
      () async {
        piano.close();
        harmony.setPitchClass(2);
        await settle();
        harmony.setStyle(HarmonyStyle.walking);
        await settle();
        expect(piano.letDown, isTrue);
        expect(piano.handOvers, 1);
      },
    );

    test('the countdown runs down while the new loop is mixed', () async {
      piano.close();
      harmony.setProgression(Progression.blues);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final left = harmony.waitLeft!;
      expect(left, lessThan(const Duration(milliseconds: 750)));
      expect(left, greaterThan(const Duration(milliseconds: 400)));
    });

    test('a hand-over asked for and then stopped does not come back with '
        'the next start', () async {
      // A tempo change holds the piano; a new progression waits behind it.
      piano.close();
      metronome.setBpm(100);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      harmony.setProgression(Progression.blues);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final stopped = harmony.stop();
      piano.open();
      await stopped;
      await settle();
      await harmony.start();
      await settle();
      expect(piano.handOver, isFalse);
      expect(piano.fromTheTop, isTrue);
      // Not awaited as a hand-over is: mixed as quickly as a start.
      expect(piano.patient, isFalse);
      expect(harmony.beatsLeft, isNull);
    });

    test('a change on the bar line with nothing to hand over from simply '
        'starts', () async {
      piano.noHandOver = true;
      final handOvers = piano.handOvers;
      harmony.setProgression(Progression.blues);
      await settle();
      expect(piano.handOvers, handOvers);
      expect(piano.handOver, isFalse);
      expect(piano.fromTheTop, isTrue);
      expect(harmony.showsWait, isFalse);
    });

    test('a change after the new loop is scheduled is a hand-over of its '
        'own', () async {
      harmony.setProgression(Progression.blues);
      await settle();
      expect(piano.handOvers, 1);
      harmony.setStyle(HarmonyStyle.walking);
      await settle();
      expect(piano.handOvers, 2);
      expect(piano.handOver, isTrue);
    });

    test('a new time signature starts the piano from the top', () async {
      metronome.setBpm(90);
      await settle();
      final plays = piano.plays;
      metronome.setSignature(TimeSignature.threeFour);
      await settle();
      expect(piano.plays, plays + 1);
      expect(piano.fromTheTop, isTrue);
    });

    test('started again, the piano starts from the top', () async {
      metronome.setBpm(90);
      await settle();
      expect(piano.fromTheTop, isFalse);
      await harmony.stop();
      await harmony.start();
      await settle();
      expect(piano.fromTheTop, isTrue);
    });

    test('a new chord on the beat in Chord mode', () async {
      harmony.setVoicing(HarmonyVoicing.chord);
      await settle();
      harmony.setStyle(HarmonyStyle.arpeggio);
      await settle();
      harmony.setChord(ChordQuality.minor);
      await settle();
      expect(piano.onTheBeat, isTrue);
      expect(piano.fromTheTop, isFalse);
    });
  });

  group('the tempo follows the finger, the sound its rest', () {
    late SilentClickOutput click;
    late MetronomeController metronome;

    setUp(() async {
      click = SilentClickOutput();
      metronome = MetronomeController(click);
      metronome.setBpm(100);
      await metronome.start();
      await settle();
    });

    tearDown(() async {
      await metronome.stop();
      metronome.dispose();
    });

    test('+ changes the number now and the sound after a rest', () async {
      final plays = click.plays;
      metronome.step(1);
      metronome.step(1);
      expect(metronome.bpm, 102);
      expect(metronome.soundingBpm, 100);
      await settle();
      expect(click.plays, plays);
      await Future<void>.delayed(MetronomeController.adjustRest);
      expect(metronome.soundingBpm, 102);
      await settle();
      expect(click.plays, plays + 1);
    });

    test('TAP is heard once the taps stop', () async {
      const beat = Duration(milliseconds: 500);
      for (var i = 0; i < 4; i++) {
        metronome.tap(beat * i);
      }
      expect(metronome.bpm, 120);
      expect(metronome.soundingBpm, 100);
      // A beat and a half with no tap: 0.75 s.
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(metronome.soundingBpm, 100);
      await Future<void>.delayed(const Duration(milliseconds: 250));
      expect(metronome.soundingBpm, 120);
    });

    test('a typed tempo is heard at once', () {
      metronome.setBpm(90);
      expect(metronome.soundingBpm, 90);
    });

    test('stopped, the tempo applies at once', () async {
      await metronome.stop();
      metronome.step(5);
      expect(metronome.soundingBpm, 105);
    });
  });

  test('the piano chosen back from the continuous tone is not counted as '
      'heard until its loop comes in', () {
    fakeAsync((async) {
      final piano = _GatedPiano();
      final harmony = HarmonyController(SilentToneOutput(), piano: piano);
      harmony
        ..setVoicing(HarmonyVoicing.progression)
        ..setContinuous(true);
      harmony.start();
      async.elapse(const Duration(milliseconds: 500));
      expect(harmony.isStarting, isFalse);
      harmony.setContinuous(false);
      piano.close();
      // Past the bar line (80 BPM in 4/4: three seconds a bar): the piano
      // is being mixed.
      async.elapse(const Duration(seconds: 3));
      expect(harmony.usesPiano, isTrue);
      expect(harmony.isStarting, isTrue);
      piano.open();
      async.flushMicrotasks();
      expect(harmony.isStarting, isFalse);
      harmony.stop();
      harmony.dispose();
    });
  });

  test('the continuous tone holds until the piano chosen back comes in on '
      'its bar line', () {
    fakeAsync((async) {
      final tone = SilentToneOutput();
      final piano = SilentPianoOutput();
      final harmony = HarmonyController(tone, piano: piano);
      harmony
        ..setVoicing(HarmonyVoicing.progression)
        ..setContinuous(true);
      harmony.start();
      async.flushMicrotasks();
      expect(tone.frequencies, isNotEmpty);
      harmony.setContinuous(false);
      // The piano is scheduled on the bar line (three seconds a bar) to
      // come in a second later, as when it waits for the metronome.
      piano.delay = const Duration(seconds: 1);
      async.elapse(const Duration(milliseconds: 3100));
      expect(piano.chords, isNotNull, reason: 'the piano is scheduled');
      expect(tone.frequencies, isNotEmpty, reason: 'no gap before it');
      async.elapse(const Duration(milliseconds: 1000));
      expect(tone.frequencies, isEmpty, reason: 'gone once the piano plays');
      harmony.stop();
      harmony.dispose();
    });
  });

  test('the tone chosen again comes back on the piano\'s next bar line and '
      'stays', () {
    fakeAsync((async) {
      final tone = SilentToneOutput();
      final piano = SilentPianoOutput();
      final harmony = HarmonyController(tone, piano: piano);
      harmony
        ..setVoicing(HarmonyVoicing.progression)
        ..setContinuous(true);
      harmony.start();
      async.flushMicrotasks();
      harmony.setContinuous(false);
      piano.delay = const Duration(seconds: 1);
      // On the bar line at 3 s the piano is scheduled to come in at 4 s;
      // the tone is chosen again before it does.
      async.elapse(const Duration(milliseconds: 3100));
      piano.delay = Duration.zero;
      harmony.setContinuous(true);
      expect(harmony.continuous, isTrue, reason: 'shown as chosen at once');
      async.elapse(const Duration(seconds: 1));
      expect(tone.frequencies, isEmpty, reason: 'the piano came in at 4 s');
      // The piano's first bar line, at 7 s: the tone again, and nothing
      // left over from the piano's start silences it after that.
      async.elapse(const Duration(milliseconds: 3100));
      expect(harmony.usesPiano, isFalse);
      expect(tone.frequencies, isNotEmpty);
      async.elapse(const Duration(seconds: 4));
      expect(tone.frequencies, isNotEmpty);
      harmony.stop();
      harmony.dispose();
    });
  });
}

/// A piano whose loops can be held back while they "mix" ([close], then
/// [open]), or fail.
class _GatedPiano extends SilentPianoOutput {
  Completer<void>? _gate;
  bool failNext = false;

  /// Says there is nothing heard to hand over from (see beginHandOver).
  bool noHandOver = false;

  @override
  Duration? beginHandOver({required Duration lead, bool letDown = true}) =>
      noHandOver ? null : super.beginHandOver(lead: lead, letDown: letDown);

  void close() => _gate ??= Completer<void>();

  void open() {
    _gate?.complete();
    _gate = null;
  }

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
    if (_gate case final gate?) await gate.future;
    if (failNext) {
      failNext = false;
      throw StateError('the piano failed');
    }
    return super.play(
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
  }
}
