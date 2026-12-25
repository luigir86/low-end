import 'dart:math' as math;
import 'dart:typed_data';

import 'audio_format.dart';

/// A bell-shaped boost (or cut) around one frequency: the "peaking" filter
/// of R. Bristow-Johnson's Audio EQ Cookbook, the one a mixing desk's
/// middle knob is.
///
/// Used to give the low sounds a little more of the middle a phone's
/// speaker plays: their fundamentals are below what it can make heard.
class PeakingFilter {
  /// [gainDb] at [hz], falling off over [octaves] (the width at half the
  /// boost), at [sampleRate].
  factory PeakingFilter({
    required double hz,
    required double gainDb,
    double octaves = 1.5,
    int sampleRate = audioSampleRate,
  }) {
    final a = math.pow(10, gainDb / 40).toDouble();
    final w0 = 2 * math.pi * hz / sampleRate;
    final sin = math.sin(w0), cos = math.cos(w0);
    final alpha = sin * _sinh(math.ln2 / 2 * octaves * w0 / sin);
    final a0 = 1 + alpha / a;
    return PeakingFilter._(
      (1 + alpha * a) / a0,
      -2 * cos / a0,
      (1 - alpha * a) / a0,
      -2 * cos / a0,
      (1 - alpha / a) / a0,
    );
  }

  PeakingFilter._(this._b0, this._b1, this._b2, this._a1, this._a2);

  final double _b0, _b1, _b2, _a1, _a2;

  static double _sinh(double x) => (math.exp(x) - math.exp(-x)) / 2;

  /// [samples] filtered, from silence before them.
  Float64List apply(List<double> samples) => _run(samples, 1);

  /// [loop] filtered as the engine repeats it: run twice round, and the
  /// second turn kept, so that the end flows into the start without a
  /// step.
  Float64List applyToLoop(List<double> loop) => _run(loop, 2);

  Float64List _run(List<double> x, int turns) {
    final out = Float64List(x.length);
    var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0;
    for (var turn = 0; turn < turns; turn++) {
      for (var i = 0; i < x.length; i++) {
        final x0 = x[i];
        final y0 = _b0 * x0 + _b1 * x1 + _b2 * x2 - _a1 * y1 - _a2 * y2;
        x2 = x1;
        x1 = x0;
        y2 = y1;
        y1 = y0;
        out[i] = y0;
      }
    }
    return out;
  }
}
