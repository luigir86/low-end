import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'browser_flac.dart';
import 'click_sound.dart';
import 'loop_engine.dart';
import 'loop_transport.dart';
import 'piano_output.dart';
import 'soloud_engine.dart';
import 'tone_output.dart';

/// The tuner's tuning fork in the voice of a violin: the A on the open
/// string, as the first violin gives it to the orchestra (see
/// tool/violin_samples.md).
///
/// One recording, made once by tool/prepare_violin.py: the first bow
/// stroke, then long bows down and up in a hall, which repeat from
/// [loopStart] to the end without a seam. It is an A at exactly 440 Hz; any
/// other reference is the same recording played a little faster or slower,
/// and − and + glide to the new pitch while it sounds.
///
/// Only the first of the frequencies given to [play] is used, and its gains
/// are ignored: the fork plays one note.
class ViolinToneOutput implements ToneOutput {
  /// On the phone's engine. Tests give an engine of their own, what starts
  /// it, and the recording.
  ViolinToneOutput({
    @visibleForTesting LoopEngine engine = LoopEngine.soloud,
    @visibleForTesting Future<void> Function()? engineReady,
    @visibleForTesting Future<Uint8List> Function()? recording,
  }) : _soloud = engine,
       _engineReady = engineReady ?? prepareSoLoud,
       _recording = recording ?? _readRecording;

  /// The pitch of the recording, in Hz.
  static const recordedHz = 440.0;

  /// Where the repeating part begins: after the first bow stroke.
  static const loopStart = Duration(milliseconds: 600);

  static const leftAsset = 'assets/violin/a4_left.flac';
  static const rightAsset = 'assets/violin/a4_right.flac';

  /// The name the recording has in the engine.
  static const sourceName = 'violin-a4.wav';

  static const _fade = Duration(milliseconds: 80);

  /// How long a new reference takes to be reached while the A sounds: a
  /// quick glide, like a finger rolling on the string, never a jump.
  static const glide = Duration(milliseconds: 120);

  final LoopEngine _soloud;
  final Future<void> Function() _engineReady;
  final Future<Uint8List> Function() _recording;

  Future<AudioSource>? _source;
  SoundHandle? _handle;
  double? _playingHz;

  /// How many times [stop] was called: a play that a stop overtook while
  /// the recording was read starts nothing.
  var _stops = 0;

  /// The two channels, read and decoded (by the browser in a web page, by
  /// the engine's decoder on the phone), as one stereo WAV file.
  static Future<Uint8List> _readRecording() async {
    Future<Float32List> channel(String asset) async {
      final data = await rootBundle.load(asset);
      final flac = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      if (await decodeFlacInBrowser(flac) case final samples?) {
        return Float32List.fromList([for (final s in samples) s / 32768]);
      }
      return decodeFlacWithEngine(flac, PianoLibrary.flacFrames(flac));
    }

    final channels = await Future.wait([
      channel(leftAsset),
      channel(rightAsset),
    ]);
    final left = channels[0], right = channels[1];
    final frames = left.length < right.length ? left.length : right.length;
    return ClickSound.stereoWav(
      Float32List.sublistView(left, 0, frames),
      Float32List.sublistView(right, 0, frames),
    );
  }

  /// The recording loaded in the engine, the first time it is asked for;
  /// kept afterwards (a few MB), so that the fork answers at once the next
  /// time.
  Future<AudioSource> _load() => _source ??= (() async {
    final engine = _engineReady()..ignore();
    final wav = await _recording();
    await engine;
    return _soloud.loadMem(sourceName, wav);
  })();

  @override
  Future<void> play(
    List<double> frequencies,
    List<double> gains,
    double volume,
  ) async {
    final hz = frequencies.first;
    final speed = hz / recordedHz;
    final stops = _stops;
    final playing = _handle;
    if (playing != null) {
      // Already sounding: the bow goes on, the pitch glides.
      if (hz != _playingHz) {
        _soloud.fadeRelativePlaySpeed(playing, speed, glide);
      }
      _soloud.fadeVolume(playing, volume, _fade);
      _playingHz = hz;
      return;
    }
    final awake = _soloud.ensure()..ignore();
    final AudioSource source;
    try {
      source = await _load();
    } catch (_) {
      // Let the next call try again.
      _source = null;
      rethrow;
    }
    await awake;
    if (stops != _stops) throw const LoopNotWanted();
    final handle = _soloud.play(
      source,
      volume: 0,
      paused: true,
      looping: true,
      loopingStartAt: loopStart,
    );
    _soloud.setRelativePlaySpeed(handle, speed);
    _soloud.setPause(handle, false);
    _soloud.fadeVolume(handle, volume, _fade);
    _handle = handle;
    _playingHz = hz;
  }

  /// Nothing to get ready per chord: the recording is read at the first
  /// [play].
  @override
  Future<void> prepare(List<(List<double>, List<double>)> sounds) async {}

  @override
  Future<void> stop() async {
    _stops++;
    final handle = _handle;
    _handle = null;
    _playingHz = null;
    if (handle == null) return;
    _soloud.fadeVolume(handle, 0, _fade);
    _soloud.scheduleStop(handle, _fade);
    await Future<void>.delayed(_fade);
  }
}
