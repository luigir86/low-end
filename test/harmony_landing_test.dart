// Which bar is really heard after a change made while a progression plays
// (RF-ARM-15, RF-ARM-23): the bars go on one after the other, whatever bar
// line the new loop lands on, and the screen names the one heard. The real
// players on an engine with no sound, the mix taking as long as a test says.

import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/audio_format.dart';
import 'package:low_end/audio/in_steps.dart';
import 'package:low_end/audio/loop_transport.dart';
import 'package:low_end/audio/piano_mixer.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/wav.dart';
import 'package:low_end/features/harmony/giro_text.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';

import 'fake_loop_engine.dart';

class _Mixer implements PianoMixer {
  /// How long a loop takes to be ready.
  Duration mix = const Duration(milliseconds: 150);
  final loops = <PianoLoop>[];

  @override
  void clear() {}

  @override
  Future<void> prepare(List<PianoChord> chords, {bool bass = false}) async {}

  @override
  Future<MixedLoop> loop(
    PianoLoop loop, {
    SlicedWork? work,
    Duration slice = Duration.zero,
  }) async {
    await Future<void>.delayed(mix);
    loops.add(loop);
    final frames =
        pulseFrames(loop.bpm) * loop.signature.beats * loop.chords.length;
    return (wav: monoWav(Float64List(frames)), scale: 1.0);
  }

  @override
  Future<Uint8List> tail(
    PianoLoop loop, {
    required double scale,
    required int position,
    Duration slice = Duration.zero,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    return monoWav(Float64List(44100));
  }
}

/// 4/4 at 80: a bar lasts 3 s.
const _bar = 3000;

class _Rig {
  _Rig(this.async, Giro giro) {
    harmony = HarmonyController(
      SilentToneOutput(),
      piano: SoLoudPianoOutput(
        transport: LoopTransport(engine: engine),
        mixer: mixer,
        engineReady: () async {},
      ),
    );
    harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setGiro(giro)
      ..start();
    go(200);
  }

  final FakeAsync async;
  final engine = FakeLoopEngine();
  final mixer = _Mixer();
  late final HarmonyController harmony;

  void go(int ms) {
    for (var i = 0; i < ms; i += 5) {
      engine.advance(const Duration(milliseconds: 5));
      async.elapse(const Duration(milliseconds: 5));
    }
  }

  /// The loops as the engine plays them, in the order they were mixed.
  List<FakeVoice> get _loops => [
    for (final v in engine.voices.values)
      if (v.name == 'piano-loop.wav') v,
  ];

  /// The bars heard now, 1 for the first: one, unless two loops overlap.
  List<int> get heard => [
    for (final (i, v) in _loops.indexed)
      if (v.soundsAt(engine.now))
        (mixer.loops[i].phase +
                    v.positionAt(engine.now).inMilliseconds ~/ _bar) %
                mixer.loops[i].chords.length +
            1,
  ];

  /// The bar the screen says is heard.
  int get shown => (harmony.leavingBar ?? harmony.step) + 1;

  /// How long to the bar line of the loop heard.
  int get toBarLine {
    final v = _loops.firstWhere((v) => v.soundsAt(engine.now));
    return _bar - v.positionAt(engine.now).inMilliseconds % _bar;
  }

  /// Stands [left] before the next bar line.
  void before(int left) => go((toBarLine - left) % _bar);

  /// The bars heard in the middle of each of the next [count] bars; the
  /// screen shows each of them.
  List<int> next(int count) {
    final bars = <int>[];
    go(toBarLine + _bar ~/ 2);
    for (var i = 0; i < count; i++) {
      if (i > 0) go(_bar);
      expect(heard, hasLength(1), reason: 'bar ${i + 1} after the change');
      expect(shown, heard.single, reason: 'bar ${i + 1} after the change');
      bars.add(heard.single);
    }
    return bars;
  }

  void dispose() {
    harmony.dispose();
    async.elapse(const Duration(seconds: 5));
  }
}

void main() {
  final eight = giroFromText('I | ii | iii | IV | V | vi | VII | bVII');
  final twelve = giroFromText(
    'I | ii | iii | IV | V | vi | VII | bVII | bIII | bVI | bII | II',
  );
  Giro changed(ChordQuality quality) =>
      Giro([...eight.bars]..[6] = GiroChord(0, 0, quality));

  void rig(String name, Giro giro, void Function(_Rig rig) body) =>
      test(name, () {
        fakeAsync((async) {
          final r = _Rig(async, giro);
          body(r);
          r.dispose();
        });
      });

  for (final (mix, left) in [(300, 1500), (1200, 1000), (3500, 1000)]) {
    rig(
      'a chord changed $left ms before the bar line, ready in $mix ms',
      eight,
      (r) {
        r
          ..go(_bar)
          ..before(left);
        expect(r.heard, [2]);
        r.mixer.mix = Duration(milliseconds: mix);
        r.harmony.editGiro(changed(ChordQuality.minor));
        expect(r.next(8), [3, 4, 5, 6, 7, 8, 1, 2]);
      },
    );

    rig(
      'a style changed $left ms before the bar line, ready in $mix ms',
      eight,
      (r) {
        r
          ..go(_bar)
          ..before(left);
        r.mixer.mix = Duration(milliseconds: mix);
        r.harmony.setStyle(HarmonyStyle.held);
        expect(r.next(4), [3, 4, 5, 6]);
      },
    );
  }

  for (final second in [1200, 400, 50]) {
    rig(
      'two changes in a bar, the second $second ms before the bar line',
      eight,
      (r) {
        r
          ..go(_bar)
          ..before(1500);
        expect(r.heard, [2]);
        r.harmony.editGiro(changed(ChordQuality.minor));
        r.before(second);
        r.harmony.editGiro(changed(ChordQuality.sus4));
        expect(r.next(5), [3, 4, 5, 6, 7]);
      },
    );
  }

  rig('twelve bars cut to eight, in the second turn', twelve, (r) {
    r
      ..go(_bar * 13)
      ..before(1500);
    expect(r.heard, [2]);
    r.harmony.editGiro(eight);
    expect(r.next(7), [3, 4, 5, 6, 7, 8, 1]);
  });

  rig('twelve bars cut to eight, on a bar that goes', twelve, (r) {
    r
      ..go(_bar * 9)
      ..before(1500);
    expect(r.heard, [10]);
    r.harmony.editGiro(eight);
    // The eleventh bar would come: the third of the eight.
    expect(r.next(3), [3, 4, 5]);
  });

  rig('four bars made eight, in the second turn', Giro(eight.bars.take(4)), (
    r,
  ) {
    r
      ..go(_bar * 5)
      ..before(1500);
    expect(r.heard, [2]);
    r.harmony.editGiro(eight);
    expect(r.next(7), [3, 4, 5, 6, 7, 8, 1]);
  });

  rig('a bar chosen is the one that comes in, however late', eight, (r) {
    r
      ..go(_bar)
      ..before(1000);
    r.mixer.mix = const Duration(milliseconds: 1200);
    r.harmony.goToBar(5);
    // One bar more of the old loop, then the sixth.
    expect(r.next(4), [3, 6, 7, 8]);
  });
}
