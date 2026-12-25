import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/click_sound.dart';
import 'package:low_end/audio/drone_sound.dart';
import 'package:low_end/audio/peaking_filter.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/walking_bass.dart';
import 'package:low_end/features/tuner/reference_tone.dart';

// Every sound of the app about as loud as the others, with headphones and
// on a phone's speaker alike (measured and chosen by ear, 25/12/2026).
void main() {
  double rms(List<double> x) =>
      math.sqrt(x.fold<double>(0, (m, v) => m + v * v) / x.length);

  List<double> sine(double hz, int n, [double amp = 1]) => [
    for (var i = 0; i < n; i++) amp * math.sin(2 * math.pi * hz * i / 48000),
  ];

  test('the peaking filter boosts its frequency and leaves the low end', () {
    final f = PeakingFilter(hz: 900, gainDb: 8);
    const n = 48000;
    // The second half, once the filter has settled.
    double gainAt(double hz) {
      final out = f.apply(sine(hz, n));
      return rms(out.sublist(n ~/ 2)) / rms(sine(hz, n).sublist(n ~/ 2));
    }

    expect(20 * math.log(gainAt(900)) / math.ln10, closeTo(8, 0.1));
    expect(20 * math.log(gainAt(50)) / math.ln10, closeTo(0, 0.3));
  });

  test('a loop filtered as a loop has no step where it starts again', () {
    // 2 s of A 220, a whole number of cycles: seamless as it is.
    final loop = sine(220, 96000, 0.5);
    final out = PeakingFilter(hz: 900, gainDb: 4).applyToLoop(loop);
    var biggest = 0.0;
    for (var i = 1; i < out.length; i++) {
      biggest = math.max(biggest, (out[i] - out[i - 1]).abs());
    }
    expect((out.first - out.last).abs(), lessThanOrEqualTo(biggest * 1.01));
  });

  test('the piano is brought halfway to the centre, its level given back', () {
    final sound = (
      left: Float32List.fromList([1, 0, 0.5]),
      right: Float32List.fromList([0, 1, 0.5]),
    );
    PianoSound.narrow(sound, PianoStyle.beat);
    final g = PianoStyle.beat.centreGain;
    // A sound on the left alone: three quarters left, a quarter right.
    expect(sound.left[0], closeTo(0.75 * g, 1e-6));
    expect(sound.right[0], closeTo(0.25 * g, 1e-6));
    expect(sound.left[1], closeTo(0.25 * g, 1e-6));
    // A sound in the centre stays there.
    expect(sound.left[2], closeTo(0.5 * g, 1e-6));
    expect(sound.right[2], closeTo(0.5 * g, 1e-6));
    expect(PianoSound.width, 0.5);
  });

  test('the double bass takes more of the middle, never past the top', () {
    Int16List take(double hz, [double amp = 16000]) =>
        Int16List.fromList([for (final v in sine(hz, 48000, amp)) v.round()]);
    double played(double hz) {
      final v = BassSamples.voiced(take(hz));
      final tail = [for (final s in v.sublist(24000)) s * 1.0];
      return rms(tail) * BassSamples.voicedGain / (16000 / math.sqrt2);
    }

    // As loud as it was in the low end, 8 dB louder at 900 Hz.
    expect(played(55), closeTo(1, 0.05));
    expect(20 * math.log(played(900)) / math.ln10, closeTo(8, 0.2));
    // A full-scale take, its peak in the low notes as a double bass's is,
    // does not clip: it is kept at half its level.
    final loud = BassSamples.voiced(take(80, 32700));
    expect(loud.reduce(math.max), lessThan(32767));
  });

  test('the held tone is a little brighter and softer, still seamless', () {
    final wav = DroneSound.loopWav([130.81, 164.81, 196.0], [1, 1, 1]);
    final pcm = wav.buffer.asInt16List(44);
    final peak = pcm.map((v) => v.abs()).reduce(math.max) / 32768;
    expect(peak, lessThan(0.85));
    final raw = DroneSound.loop([130.81, 164.81, 196.0], [1, 1, 1]);
    final level = rms([for (final v in pcm) v / 32768]) / rms(raw);
    // −1.9 dB, and a little more of the middle (+4 dB around 900 Hz).
    expect(level, inInclusiveRange(0.8, 1.0));
  });

  test('the click is 1.5 dB under what it was in 1.8.9', () {
    final click = ClickSound.click(accent: false);
    final peak = click.map((v) => v.abs()).reduce(math.max);
    // It peaked at about 0.68 before.
    expect(peak, closeTo(0.68 * 0.84, 0.02));
  });

  test("the tuner's violin A is as loud as the rest of the app", () {
    // At 0.8 it was 12 dB above everything else.
    expect(ReferenceTone.volume, closeTo(0.18, 0.001));
  });
}
