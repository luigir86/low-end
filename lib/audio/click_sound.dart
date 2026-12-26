import 'dart:math' as math;
import 'dart:typed_data';

import '../features/metronome/subdivision.dart';
import '../features/metronome/time_signature.dart';
import 'audio_format.dart';
import 'wav.dart';

/// The metronome click, made in code: a short, dry woodblock-like tick, the
/// kind DAWs use, pitched in the middle so it cuts through without tiring
/// the ear. The first beat of the bar is a little higher, to hear the "one".
/// The clicks between the beats are the same tick, softer.
abstract final class ClickSound {
  /// The engine's rate (see engineSampleRate), so nothing is resampled.
  static const sampleRate = audioSampleRate;

  /// Pitch of the plain click and of the accented first beat, in Hz.
  static const plainHz = 800.0;
  static const accentHz = 1000.0;

  /// Pitch of the first pulse of each group, in 6/8 and the like.
  static const groupHz = 900.0;

  static const _length = Duration(milliseconds: 60);

  /// The click's level: 1.5 dB under the one it had until 1.8.9, so that,
  /// with the headphones and the phone's speaker taken together, it is as
  /// loud as Harmony's piano (measured 25/12/2026). On the speaker it stood
  /// out: it is all in the middle, which the speaker plays, while the piano
  /// loses its low notes there.
  static const _level = 0.84;

  /// Level of the clicks between the beats, against a plain click.
  static const _skipLevel = 0.45;

  /// The clicks a bar is made of, made once: they never change.
  static final _plain = click(accent: false);
  static final _accent = click(accent: true);
  static final _group = click(accent: false, hz: groupHz);
  static final _skip = skip();

  /// One click, samples from -1 to 1.
  static Float64List click({required bool accent, double? hz}) {
    final f = hz ?? (accent ? accentHz : plainHz);
    final n = _length.inMicroseconds * sampleRate ~/ 1000000;
    final random = math.Random(accent ? 1 : 2);
    return Float64List.fromList([
      for (var i = 0; i < n; i++) _sample(i / sampleRate, f, random),
    ]);
  }

  static double _sample(double t, double f, math.Random random) {
    // Half a millisecond of attack, then a quick decay: a tick, not a beep.
    final envelope = (1 - math.exp(-t / 0.0005)) * math.exp(-t / 0.018);
    final body =
        math.sin(2 * math.pi * f * t) +
        // A faster-fading inharmonic partial gives the wooden colour.
        0.4 * math.sin(2 * math.pi * f * 2.76 * t) * math.exp(-t / 0.008);
    // A touch of noise for the first two milliseconds: the strike.
    final strike = t < 0.002 ? (random.nextDouble() * 2 - 1) * 0.3 : 0.0;
    return _level * (0.8 * envelope * (body / 1.4) + strike * (1 - t / 0.002));
  }

  /// The clicks of a [Subdivision] between the beats: a plain
  /// click, softer.
  static Float64List skip() {
    final tick = click(accent: false);
    for (var i = 0; i < tick.length; i++) {
      tick[i] *= _skipLevel;
    }
    return tick;
  }

  /// One whole bar at [bpm], a click at the start of each beat, as a WAV
  /// file: the audio engine loops it, so the beats stay exactly in time
  /// however busy the phone is. [subdivision] adds the softer clicks inside
  /// each beat, and only applies to bars counted in quarters; in eighths
  /// (6/8, 7/8) the bar is played plain. With [backbeat], in 2/4 and 4/4,
  /// the beats 1 and 3 are silent, with what is inside them: the clicks
  /// fall on 2 and 4 only.
  static Uint8List bar({
    required int bpm,
    TimeSignature signature = TimeSignature.fourFour,
    Subdivision subdivision = Subdivision.quarters,
    bool backbeat = false,
  }) {
    final beats = signature.beats;
    final beatLength = pulseFrames(bpm);
    final samples = Float64List(beatLength * beats);
    final inEighths = signature.denominator == 8;
    final inner = inEighths ? const <double>[] : subdivision.inner;
    final offBeats = backbeat && signature.hasBackbeat;
    void put(int at, Float64List note) {
      // A late note at a fast tempo stops at the end of the bar. Added to
      // what is there, so that a click never cuts the one before it short.
      final n = math.min(note.length, samples.length - at);
      for (var i = 0; i < n; i++) {
        samples[at + i] += note[i];
      }
    }

    for (var b = 0; b < beats; b++) {
      if (offBeats && b.isEven) continue;
      final tick = switch (signature.accent(b)) {
        0 => _accent,
        1 => _group,
        _ => _plain,
      };
      put(b * beatLength, tick);
      for (final fraction in inner) {
        put(b * beatLength + (beatLength * fraction).round(), _skip);
      }
    }
    return monoWav(samples);
  }
}
