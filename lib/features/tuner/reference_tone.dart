import 'package:flutter/foundation.dart';

import '../../audio/loop_transport.dart';
import '../../audio/tone_output.dart';

/// The tuner's tuning fork: the reference A (A4, at the hertz chosen) held
/// for tuning by ear, in the voice of a violin's open A string (see
/// ViolinToneOutput). It has a tone output of its own, so the note and
/// chord chosen in Harmony stay as they are.
///
/// It only plays: the app pauses everything else when it starts, turns the
/// microphone off (the tuner would hear its own A), and stops it when the
/// tuner listens again, another sound starts or the tuner leaves the screen
/// (see low_end_app.dart).
class ReferenceTone extends ChangeNotifier {
  ReferenceTone(this._output);

  final ToneOutput _output;

  /// As loud as the rest of the app: at 0.8 the violin was 12 dB above
  /// Harmony and the click (measured 25/12/2026), and changing to the tuner
  /// made the volume jump.
  static const volume = 0.18;

  var _playing = false;
  var _a4 = 440.0;
  var _disposed = false;

  /// True as soon as a start is asked, until it is stopped.
  bool get isPlaying => _playing;

  /// The frequency it plays, in Hz.
  double get a4 => _a4;

  /// Plays the A at [_a4]; already playing, nothing changes.
  Future<void> start() async {
    if (_playing || _disposed) return;
    _playing = true;
    _notify();
    await _play();
  }

  Future<void> stop() async {
    if (!_playing) return;
    _playing = false;
    _notify();
    await _output.stop();
  }

  Future<void> toggle() => _playing ? stop() : start();

  /// The reference A changed (− and +, the settings): playing, the A
  /// glides to it without stopping.
  Future<void> setReferencePitch(double hz) async {
    if (hz == _a4) return;
    _a4 = hz;
    if (_playing) {
      _notify();
      await _play();
    }
  }

  // One play at a time (see ToneOutput.play): a new A asked meanwhile is
  // played once the one under way is done.
  var _busy = false;
  var _again = false;

  Future<void> _play() async {
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    try {
      do {
        _again = false;
        if (!_playing) break;
        try {
          await _output.play([_a4], const [1], volume);
        } on LoopNotWanted {
          // Stopped while the tone was being made; started again meanwhile,
          // the loop plays it.
        }
      } while (_again);
    } catch (error) {
      // No sound: the fork must not look lit while silent.
      debugPrint('The reference tone could not play: $error');
      if (_playing) {
        _playing = false;
        _notify();
      }
    } finally {
      _busy = false;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_playing) {
      _playing = false;
      _output.stop();
    }
    super.dispose();
  }
}
