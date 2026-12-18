import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/bar_loop_player.dart';
import 'package:low_end/audio/loop_transport.dart';

import 'fake_loop_engine.dart';

/// An engine that has not started yet: SoLoud then throws at any question,
/// as it does before `SoLoud.init` has finished.
class _NotStarted extends FakeLoopEngine {
  var started = false;

  void _check() {
    if (!started) throw StateError('SoLoud has not been initialized yet');
  }

  @override
  Future<void> ensure() async => started = true;

  @override
  Duration getEngineTime() {
    _check();
    return super.getEngineTime();
  }

  @override
  bool getIsValidVoiceHandle(handle) {
    _check();
    return super.getIsValidVoiceHandle(handle);
  }
}

/// The continuous tone stops the piano before its first sound: with the
/// engine not yet started (a touch in the first moments, a slow phone, the
/// app opened on the continuous tone), that stop must not fail the sound.
void main() {
  test('stopping a loop player that never played asks the engine '
      'nothing', () async {
    final engine = _NotStarted();
    final piano = BarLoopPlayer(
      'piano',
      follows: true,
      transport: LoopTransport(engine: engine),
    );
    await piano.stop();
    await piano.stop(tailFor: (_) async => fakeWav(Duration.zero));
    expect(engine.started, isFalse);
  });

  test('once it has played, a stop still lets the loop go', () async {
    final engine = _NotStarted()..started = true;
    final piano = BarLoopPlayer(
      'piano',
      transport: LoopTransport(engine: engine),
    );
    const bar = Duration(seconds: 2);
    await piano.play(fakeWav(bar), bar);
    expect(engine.playing('piano-loop.wav'), hasLength(1));
    await piano.stop();
    expect(engine.playing('piano-loop.wav'), isEmpty);
  });
}
