import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

/// The loudness of a track over time, as the strongest sample of each 10 ms:
/// what the ring of the Player draws as its wave (RF-PLY-15). It fills up as
/// the file is read, so a screen draws what has arrived and asks again when
/// [version] grows.
class TrackPeaks extends ChangeNotifier {
  /// With [fullScale] the heights are measured against the loudest sample
  /// there can be, not the loudest arrived so far: a take being recorded,
  /// whose wave must not change size as it grows, and stays small when the
  /// microphone hears little.
  TrackPeaks({this.fullScale = false});

  final bool fullScale;

  /// Every value covers this much of the track.
  static const frame = Duration(milliseconds: 10);

  /// How far below the strongest peak the wave goes before it is drawn flat.
  static const rangeDb = 48.0;

  /// The largest value of a peak: 16-bit samples.
  static const maxValue = 32767;

  var _data = Uint16List(1024);
  var _length = 0;
  var _strongest = 0;
  var _version = 0;
  var _complete = false;
  Uint16List? _sketch;
  var _sketchFrames = 0;
  var _failed = false;

  /// Frames arrived so far.
  int get length => _length;

  /// True when there is something to draw: peaks, or a [sketch].
  bool get drawable => _length > 0 || _sketch != null;

  /// True once the whole track has been read.
  bool get complete => _complete;

  /// True when the track could not be read (or is too long to try in a web
  /// page): there is no wave, and nothing is said.
  bool get failed => _failed;

  /// Grows at every [add], so that a painter keeps what it drew while it
  /// has not changed.
  int get version => _version;

  /// Adds the peaks read after those already here (0..[maxValue], the
  /// strongest sample of those 10 ms, of any channel).
  void add(Uint16List chunk) {
    if (_complete || _failed || chunk.isEmpty) return;
    final needed = _length + chunk.length;
    if (needed > _data.length) {
      var size = _data.length;
      while (size < needed) {
        size *= 2;
      }
      _data = Uint16List(size)..setRange(0, _length, _data);
    }
    _data.setRange(_length, needed, chunk);
    for (final peak in chunk) {
      if (peak > _strongest) _strongest = peak;
    }
    _length = needed;
    _version++;
    notifyListeners();
  }

  /// A rough wave of the whole track, [values] spread evenly over its
  /// [duration], drawn where the peaks have not arrived yet: a long track
  /// shows its shape at once (28 December 2026).
  void sketch(Uint16List values, Duration duration) {
    final frames = duration.inMicroseconds ~/ frame.inMicroseconds;
    if (_complete || _failed || values.isEmpty || frames <= 0) return;
    _sketch = values;
    _sketchFrames = frames;
    for (final peak in values) {
      if (peak > _strongest) _strongest = peak;
    }
    _version++;
    notifyListeners();
  }

  /// The whole track has been read.
  void finish() {
    if (_complete || _failed) return;
    _complete = true;
    // Every peak is here: the sketch is not needed any more.
    _sketch = null;
    _version++;
    notifyListeners();
  }

  /// The track cannot be read: what arrived stays, nothing more comes.
  void fail() {
    if (_complete || _failed) return;
    _failed = true;
    // A sketch was only waiting for the peaks.
    _sketch = null;
    _version++;
    notifyListeners();
  }

  /// The heights, 0 to 1, of [count] equal slices of the track between
  /// [from] and [to]: for each, the strongest peak in it, in decibels
  /// against the strongest peak arrived so far, over [rangeDb] (0 dB is 1,
  /// [rangeDb] below or less is 0). For a slice not read yet, its height in
  /// the [sketch], or NaN without one.
  Float32List heights(Duration from, Duration to, int count) {
    final out = Float32List(count);
    if (count == 0) return out;
    final unit = frame.inMicroseconds;
    final first = from.inMicroseconds / unit;
    final span = (to - from).inMicroseconds / unit;
    for (var i = 0; i < count; i++) {
      final a = (first + span * i / count).floor();
      final b = math.max(a + 1, (first + span * (i + 1) / count).floor());
      if (a >= _length) {
        out[i] = _sketched(a, b);
        continue;
      }
      var peak = 0;
      for (var k = math.max(a, 0); k < math.min(b, _length); k++) {
        if (_data[k] > peak) peak = _data[k];
      }
      out[i] = _height(peak);
    }
    return out;
  }

  /// The height of frames [a] to [b] from the sketch; NaN without one.
  double _sketched(int a, int b) {
    final sketch = _sketch;
    if (sketch == null) return double.nan;
    final n = sketch.length;
    final first = math.min(n - 1, a * n ~/ _sketchFrames);
    final last = math.min(n, math.max(first + 1, b * n ~/ _sketchFrames));
    var peak = 0;
    for (var k = first; k < last; k++) {
      if (sketch[k] > peak) peak = sketch[k];
    }
    return _height(peak);
  }

  double _height(int peak) {
    final top = fullScale ? maxValue : _strongest;
    if (peak <= 0 || top <= 0) return 0;
    final db = 20 * math.log(peak / top) / math.ln10;
    return (1 + db / rangeDb).clamp(0.0, 1.0);
  }
}
