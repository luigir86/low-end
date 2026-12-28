import 'dart:math' as math;
import 'dart:typed_data';

/// Finds the fundamental frequency of a single note with the YIN algorithm
/// (de Cheveigné and Kawahara, 2002), which copes well with the strong
/// overtones of bass strings.
class PitchDetector {
  PitchDetector({
    required this.sampleRate,
    this.minFrequency = 28,
    this.maxFrequency = bassMaxFrequency,
    this.threshold = 0.15,
    this.minLevel = 0.001,
    this.holdThreshold = 0.35,
  });

  final int sampleRate;

  /// The highest note looked for when tuning a bass: the top of the neck and
  /// the harmonics bassists tune with, leaving out voices and hiss.
  static const bassMaxFrequency = 700.0;

  /// The highest note looked for otherwise: the top of a violin's E string
  /// (E7, 2637 Hz) and of a flute or a piccolo's usual range.
  static const maxHighFrequency = 2800.0;

  /// Lowest frequency it can find; 28 Hz leaves room below the low B
  /// (30.9 Hz) of five-string basses.
  final double minFrequency;

  /// Highest frequency it can find: [bassMaxFrequency] for a bass, up to
  /// [maxHighFrequency] for the violin and the winds. It can change between
  /// readings (the window does not depend on it).
  double maxFrequency;

  /// How periodic the sound must be, 0 to 1: lower is stricter.
  final double threshold;

  /// How periodic the sound must be to keep following a note already heard
  /// (see [detect]): a fading string is less clean than a fresh one.
  final double holdThreshold;

  /// Quieter sounds (root mean square, samples from -1 to 1) are ignored.
  /// An electric bass heard acoustically, without an amplifier, is faint.
  final double minLevel;

  /// While following a note already heard (see [detect]) a third of
  /// [minLevel] is enough: a ringing string keeps going well below the level
  /// it needed to be noticed.
  double get _holdLevel => minLevel / 3;

  int get _maxLag => (sampleRate / minFrequency).ceil();
  int get _minLag => (sampleRate / maxFrequency).floor();

  /// Samples needed for one reading: three periods of the lowest note.
  int get windowSize => 3 * _maxLag;

  /// Returns the frequency in Hz, or null when [samples] hold no clear note
  /// (silence or noise). [samples] should be [windowSize] long.
  ///
  /// [expected] is the note heard just before, if any: when nothing passes
  /// the strict [threshold], a dip within a semitone of it that passes
  /// [holdThreshold] still counts, so a ringing string is followed until it
  /// has really faded.
  double? detect(Float64List samples, {double? expected}) {
    final n = samples.length;
    final maxLag = math.min(_maxLag, n ~/ 2);
    final width = n - maxLag;
    if (maxLag <= _minLag) return null;

    var energy = 0.0;
    for (var i = 0; i < n; i++) {
      energy += samples[i] * samples[i];
    }
    final level = math.sqrt(energy / n);
    if (level < (expected == null ? minLevel : _holdLevel)) return null;

    // Cumulative mean normalised difference for each lag, worked out only
    // as far as it is read: once the period is found, the longer lags (most
    // of the work, for any note but the lowest) are not needed.
    final d = Float64List(maxLag + 1)..[0] = 1;
    var runningSum = 0.0;
    var filled = 0;
    void fill(int upTo) {
      for (var lag = filled + 1; lag <= upTo; lag++) {
        var sum = 0.0;
        for (var i = 0; i < width; i++) {
          final delta = samples[i] - samples[i + lag];
          sum += delta * delta;
        }
        runningSum += sum;
        d[lag] = runningSum == 0 ? 1 : sum * lag / runningSum;
      }
      if (upTo > filled) filled = upTo;
    }

    // The first dip under the threshold is the period; later dips are
    // multiples of it. A first dip above [maxFrequency] means a sound too
    // high for the instrument (for a bass, a voice or a whistle): its
    // multiples would pass for a lower note, so it is dropped whole, also when a note was heard just
    // before (the hold search below would otherwise find such a multiple).
    for (var lag = 2; lag < maxLag; lag++) {
      fill(lag);
      if (d[lag] >= threshold) continue;
      // The bottom of the dip is its lowest point, not the first place the
      // curve stops falling: with noise (a low string heard through room
      // sound has only three periods in the window) the curve ripples on
      // the way down and stopping at the first ripple reads sharp.
      var end = lag;
      while (end + 1 < maxLag) {
        fill(end + 1);
        if (d[end + 1] >= threshold) break;
        end++;
      }
      for (var i = lag; i <= end; i++) {
        if (d[i] < d[lag]) lag = i;
      }
      if (lag < _minLag) return null;
      lag = _octaveBelow(d, lag, maxLag, fill);
      // What [_period] reads: the next lag, and for a short period its
      // multiples up to [_farthest].
      fill(lag < _shortPeriod ? math.min(maxLag, _farthest + 4) : lag + 1);
      return sampleRate / _period(d, lag, maxLag);
    }

    if (expected == null) return null;
    fill(maxLag);
    final period = sampleRate / expected;
    final from = math.max((period / 1.06).floor(), math.max(_minLag, 2));
    final to = math.min((period * 1.06).ceil(), maxLag - 1);
    var best = -1;
    for (var lag = from; lag <= to; lag++) {
      if (best < 0 || d[lag] < d[best]) best = lag;
    }
    if (best < 0 || d[best] >= holdThreshold) return null;
    // The lowest point of the search range may sit on its edge, on the
    // slope of a dip outside it: only a real dip is worth placing finely.
    final isDip = d[best - 1] >= d[best] && d[best] <= d[best + 1];
    final hz = sampleRate / (isDip ? _refine(d, best) : best.toDouble());
    if (!hz.isFinite || hz < minFrequency || hz > maxFrequency) return null;
    return hz;
  }

  /// The period of a low string whose octave is louder than itself: [lag],
  /// or the dip twice as far when that one is far deeper.
  ///
  /// Just after the pluck a bass's low E♭ is mostly its second harmonic: the
  /// dip at half the period passes the threshold, but shallow, while the
  /// true one is nearly a zero. A note really that high repeats as well at
  /// twice its period, not better.
  int _octaveBelow(
    Float64List d,
    int lag,
    int maxLag,
    void Function(int upTo) fill,
  ) {
    if (sampleRate / lag >= _lowNote ||
        2 * lag + 4 >= maxLag ||
        d[lag] <= _cleanDip) {
      return lag;
    }
    final reach = math.max(2, (lag * 0.04).ceil());
    final to = math.min(maxLag - 1, 2 * lag + reach);
    fill(to);
    var twice = 2 * lag - reach;
    for (var i = twice; i <= to; i++) {
      if (d[i] < d[twice]) twice = i;
    }
    return d[twice] < d[lag] / 2 ? twice : lag;
  }

  /// Below this, in Hz, a note may be the octave of a bass string (see
  /// [_octaveBelow]).
  static const _lowNote = 100.0;

  /// A dip this deep is a note of its own.
  static const _cleanDip = 0.03;

  /// The period whose first dip is at [lag], to a fraction of a sample.
  ///
  /// A high note's period is only a few samples long (a violin's top E,
  /// six at 16 kHz), so placing its dip to a tenth of a sample would still
  /// leave it many cents off. Its multiples, further along, are as clean:
  /// the one near the end of the curve, divided by how many periods it
  /// holds, is as precise as a low note's.
  double _period(Float64List d, int lag, int maxLag) {
    var period = _refine(d, lag);
    if (lag >= _shortPeriod) return period;
    // Doubling the multiple each time keeps the guess of where its dip lies
    // within a sample or two.
    for (var k = 2; period * k < math.min(maxLag - 3, _farthest); k *= 2) {
      final expected = (period * k).round();
      var best = expected;
      for (var i = expected - 2; i <= expected + 2; i++) {
        if (d[i] < d[best]) best = i;
      }
      // A multiple with no clean dip (a sound that drifts) says no more.
      if (d[best] >= threshold * 2) break;
      period = _refine(d, best) / k;
    }
    return period;
  }

  /// Periods shorter than this many samples are placed by their multiples
  /// (see [_period]); longer ones already are precise.
  static const _shortPeriod = 64;

  /// How far along the curve the multiples are looked for, in samples.
  static const _farthest = 320;

  /// Places the minimum between samples with a parabola through its
  /// neighbours, for sub-sample precision. The shift is kept within one
  /// sample, where a flat or noisy curve could otherwise throw it far off.
  double _refine(Float64List d, int lag) {
    final a = d[lag - 1], b = d[lag], c = d[lag + 1];
    final curvature = a - 2 * b + c;
    if (curvature == 0) return lag.toDouble();
    final shift = (a - c) / (2 * curvature);
    return lag + (shift.isFinite ? shift.clamp(-1.0, 1.0) : 0.0);
  }
}
