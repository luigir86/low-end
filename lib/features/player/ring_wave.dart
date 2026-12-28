import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../../widgets/dial.dart';
import 'ring_window.dart';
import 'time_scale.dart';
import 'track_peaks.dart';

/// The wave of the track on the ring (RF-PLY-03, RF-PLY-15): one
/// continuous shape round the ring, standing on its inner edge, its outer
/// edge as far out as the loudness of each moment. The ring itself is only
/// its two edges, the same with a track or without, so that nothing jumps
/// when a track opens (Luigi, 28 December 2026: the bars only decorated, and
/// a full ring was too heavy); the wave fills it up in the direction of the
/// clock as the file is read.
class RingWave extends CustomPainter {
  RingWave({
    required this.peaks,
    required this.window,
    required this.color,
    this.passage,
    this.passageColor,
    this.edge,
  }) : super(repaint: peaks);

  /// The loudness to draw; none for a ring with no wave.
  final TrackPeaks? peaks;
  final RingWindow window;
  final Color color;

  /// A stretch of the window drawn in [passageColor] instead (the passage
  /// that repeats).
  final (Duration, Duration)? passage;
  final Color? passageColor;

  /// The colour of the ring's two edges; without it they are not drawn.
  final Color? edge;

  /// How many points go round the outer edge of the wave, whatever the
  /// length of the track: about one every 4 dp on a phone, close enough
  /// for a smooth line, few enough to work out at every new piece read.
  static const count = 240;

  /// How far out the quietest moment reaches, in dp: a thin line, so that a
  /// silence still shows as read.
  static const quiet = 4.0;

  /// The inner and outer radius of the wave at [height] (0..1) on [dial].
  ///
  /// The wave stands on the ring's inner edge and grows outwards, as the
  /// blocks of the tuner's inner band do: so the empty middle of the dial
  /// is as big as on the other tabs, whatever the loudness.
  static (double, double) radii(DialGeometry dial, double height) {
    final length = quiet + (dial.ringWidth - quiet) * height.clamp(0.0, 1.0);
    return (dial.ringInner, dial.ringInner + length);
  }

  /// How many of [heights], from the first, are read: up to the first NaN
  /// (the file is read from its start).
  static int readCount(Float32List heights) {
    for (var i = 0; i < heights.length; i++) {
      if (heights[i].isNaN) return i;
    }
    return heights.length;
  }

  /// The shape of the first [read] of [heights] on [dial]: from the top,
  /// clockwise, between the ring's inner edge and a smooth line through
  /// the height of each slice at its middle. A whole turn closes on itself.
  static Path wavePath(DialGeometry dial, Float32List heights, int read) {
    final n = heights.length;
    final c = dial.center;
    Offset at(double r, double turn) {
      final a = turn * 2 * math.pi;
      return c + Offset(math.sin(a), -math.cos(a)) * r;
    }

    double outer(int i) => radii(dial, heights[i]).$2;
    final whole = read >= n;
    final path = Path();
    // Through the middle of each slice, smoothed: a curve from midpoint to
    // midpoint with the slice's own point as the control.
    final first = whole
        ? at((outer(n - 1) + outer(0)) / 2, 0)
        : at(outer(0), 0);
    path.moveTo(first.dx, first.dy);
    for (var i = 0; i < read; i++) {
      final via = at(outer(i), (i + 0.5) / n);
      final Offset to;
      if (i + 1 < read) {
        to = at((outer(i) + outer(i + 1)) / 2, (i + 1) / n);
      } else {
        to = whole ? first : at(outer(i), read / n);
      }
      path.quadraticBezierTo(via.dx, via.dy, to.dx, to.dy);
    }
    final ring = Rect.fromCircle(center: c, radius: dial.ringInner);
    if (whole) {
      return path
        ..close()
        ..fillType = PathFillType.evenOdd
        ..addOval(ring);
    }
    final end = read / n * 2 * math.pi;
    final inner = at(dial.ringInner, read / n);
    path
      ..lineTo(inner.dx, inner.dy)
      ..arcTo(ring, end - math.pi / 2, -end, false);
    return path..close();
  }

  /// The heights last worked out for each track's peaks, with the version of
  /// the peaks and the window they were for: kept beside the peaks, not in
  /// the painter, which is made again at every build of the dial (a drag
  /// of A or B with the loop on).
  static final _worked = Expando<((int, RingWindow), Float32List)>();

  @override
  void paint(Canvas canvas, Size size) {
    final dial = PlayerDialGeometry(size);
    final edge = this.edge;
    if (edge != null) {
      final line = Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = DialGeometry.edgeWidth;
      canvas
        ..drawCircle(dial.center, dial.ringInner, line)
        ..drawCircle(dial.center, dial.ringOuter, line);
    }
    final peaks = this.peaks;
    if (peaks == null || window.length <= Duration.zero || peaks.length == 0) {
      return;
    }
    // Worked out again only when the peaks or the window change.
    final key = (peaks.version, window);
    var heights = switch (_worked[peaks]) {
      (final k, final h) when k == key => h,
      _ => null,
    };
    if (heights == null) {
      heights = peaks.heights(window.from, window.to, count);
      _worked[peaks] = (key, heights);
    }
    final read = readCount(heights);
    if (read == 0) return;
    final wave = wavePath(dial, heights, read);
    canvas.drawPath(wave, Paint()..color = color);
    final stretch = passage, inside = passageColor;
    if (stretch == null || inside == null) return;
    final length = window.length.inMicroseconds;
    double turn(Duration at) =>
        ((at - window.from).inMicroseconds / length).clamp(0.0, 1.0);
    final from = turn(stretch.$1), to = turn(stretch.$2);
    if (to <= from) return;
    canvas
      ..save()
      ..clipPath(
        Path()
          ..moveTo(dial.center.dx, dial.center.dy)
          ..arcTo(
            Rect.fromCircle(center: dial.center, radius: dial.radius),
            from * 2 * math.pi - math.pi / 2,
            (to - from) * 2 * math.pi,
            false,
          )
          ..close(),
      )
      ..drawPath(wave, Paint()..color = inside)
      ..restore();
  }

  @override
  bool shouldRepaint(RingWave old) =>
      old.peaks != peaks ||
      old.window != window ||
      old.color != color ||
      old.passage != passage ||
      old.passageColor != passageColor ||
      old.edge != edge;
}
