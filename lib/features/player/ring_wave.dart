import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../widgets/dial.dart';
import 'ring_window.dart';
import 'time_scale.dart';
import 'track_peaks.dart';

/// The wave of the track on the ring (RF-PLY-03, RF-PLY-15): thin bars
/// round the ring, each as long as the loudness of its stretch, standing on
/// the inner edge of the ring like the blocks of the tuner's inner band. Where nothing is
/// read yet, or there is no track, the bars rest: all the same length, off,
/// with an edge, as the segments of the other dials (26 December 2026). It
/// fills up in the direction of the clock as the file is read.
class RingWave extends CustomPainter {
  RingWave({
    required this.peaks,
    required this.window,
    required this.color,
    this.passage,
    this.passageColor,
    this.rest,
    this.restEdge,
    this.restHeight = idle,
  }) : super(repaint: peaks);

  /// The loudness to draw; none for a ring that only rests.
  final TrackPeaks? peaks;
  final RingWindow window;
  final Color color;

  /// A stretch of the window drawn in [passageColor] instead (the passage
  /// that repeats).
  final (Duration, Duration)? passage;
  final Color? passageColor;

  /// The fill and edge of a resting bar; without [rest], a bar not read is
  /// not drawn.
  final Color? rest;
  final Color? restEdge;

  /// How tall the ring rests when there are no [peaks].
  final double restHeight;

  /// How many bars go round the ring, whatever the length of the track:
  /// 36, wide, since 28 December 2026 (Luigi: 72 thin ones looked crowded,
  /// with a track and without).
  static const count = 36;

  /// How much of its share of the turn a bar fills: the rest is the gap,
  /// a little narrower than a bar.
  static const fill = 0.6;

  /// Half the length of a bar, as a fraction of the ring's thickness: the
  /// quietest, and how much more the loudest.
  static const flat = 0.06;
  static const swell = 0.44;

  /// The height of a resting bar while a track is open and its wave not
  /// read yet: about half the ring, as long as a block of the tuner's inner
  /// band.
  static const resting = 0.4;

  /// The height of the resting bars of a Player with no track: nearly the
  /// whole ring, so that the empty dial is as full as the other tabs'
  /// (Luigi, 27 December 2026: half the ring looked too short).
  static const idle = 0.9;

  /// The softness of a bar's corners, in dp.
  static const corner = 2.0;

  /// The inner and outer radius of a bar of [height] (0..1) on [dial].
  ///
  /// Every bar stands on the ring's inner edge and grows outwards, as the
  /// blocks of the tuner's inner band do: so the empty middle of the dial
  /// is as big as on the other tabs, whatever the bars' length (Luigi,
  /// 26 December 2026; centred on the ring, short resting bars left a
  /// larger hole there).
  static (double, double) radii(DialGeometry dial, double height) {
    final length = dial.ringWidth * 2 * (flat + swell * height.clamp(0.0, 1.0));
    return (dial.ringInner, dial.ringInner + length);
  }

  /// Paints the bars of [heights] on [dial]: [colorOf] the bar at an index
  /// that is read, and a resting bar of [restHeight] in [rest] with
  /// [restEdge] where the height is NaN (only up to the first NaN without
  /// [rest]).
  static void paintBars(
    Canvas canvas,
    DialGeometry dial,
    Float32List heights, {
    required Color Function(int index) colorOf,
    Color? rest,
    Color? restEdge,
    double restHeight = resting,
  }) {
    final step = 2 * math.pi / heights.length;
    for (var i = 0; i < heights.length; i++) {
      final h = heights[i];
      if (h.isNaN && rest == null) return;
      final (inner, outer) = radii(dial, h.isNaN ? restHeight : h);
      dial.paintSegment(
        canvas,
        startAngle: i * step + step * (1 - fill) / 2,
        sweep: step * fill,
        color: h.isNaN ? rest! : colorOf(i),
        inner: inner,
        outer: outer,
        border: h.isNaN ? restEdge : null,
        corner: corner,
      );
    }
  }

  /// A whole ring of resting bars.
  static Float32List restingHeights() =>
      Float32List(count)..fillRange(0, count, double.nan);

  /// The bars last worked out for each track's peaks, with the version of
  /// the peaks and the window they were for: kept beside the peaks, not in
  /// the painter, which is made again at every build of the dial (a drag
  /// of A or B with the loop on).
  static final _worked = Expando<((int, RingWindow), Float32List)>();

  @override
  void paint(Canvas canvas, Size size) {
    final dial = PlayerDialGeometry(size, timed: window.length > Duration.zero);
    final peaks = this.peaks;
    if (peaks == null || window.length <= Duration.zero) {
      if (rest != null) {
        paintBars(
          canvas,
          dial,
          restingHeights(),
          colorOf: (_) => color,
          rest: rest,
          restEdge: restEdge,
          restHeight: restHeight,
        );
      }
      return;
    }
    // The bars are worked out again only when the peaks or the window
    // change.
    final key = (peaks.version, window);
    var heights = switch (_worked[peaks]) {
      (final k, final h) when k == key => h,
      _ => null,
    };
    if (heights == null) {
      heights = peaks.length == 0
          ? restingHeights()
          : peaks.heights(window.from, window.to, count);
      _worked[peaks] = (key, heights);
    }
    final stretch = passage, inside = passageColor;
    Color colorOf(int i) {
      if (stretch == null || inside == null) return color;
      final at = window.from + window.length * ((i + 0.5) / count);
      return at >= stretch.$1 && at <= stretch.$2 ? inside : color;
    }

    paintBars(
      canvas,
      dial,
      heights,
      colorOf: colorOf,
      rest: rest,
      restEdge: restEdge,
    );
  }

  @override
  bool shouldRepaint(RingWave old) =>
      old.peaks != peaks ||
      old.window != window ||
      old.color != color ||
      old.passage != passage ||
      old.passageColor != passageColor ||
      old.rest != rest ||
      old.restEdge != restEdge ||
      old.restHeight != restHeight;
}
