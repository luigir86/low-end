import 'package:material_ui/material_ui.dart';

import 'brand.dart';

/// The lion wears a Santa hat from 20 December to 6 January inclusive, by
/// the phone's own date. Only on the lion inside the app (the startup and
/// the About logo): the launcher icon never changes, because swapping it can
/// remove the app from the Home screen on some launchers (1 December 2026).
/// MainActivity.kt keeps the same dates for the Android 13+ splash.
bool isChristmasTime(DateTime now) =>
    (now.month == 12 && now.day >= 20) || (now.month == 1 && now.day <= 6);

/// Paints the hat on the lion drawn by tool/make_icons_test.dart, whose
/// height is [fill] of the square it is painted in (0.5 for
/// `assets/brand/mark.png` and the splash, 0.8 for the logo). The shapes are
/// in the 864-unit square of the mark, where the lion is 432 units tall.
class SantaHatPainter extends CustomPainter {
  const SantaHatPainter({this.fill = 0.5});

  final double fill;

  static const _unit = 864.0;

  // Traced from Luigi's draft (Low-End-Natale-handoff.zip, 1 December
  // 2026) and placed on the official lion: the red cap, the ivory brim and
  // the pompom, in mark units.
  static const _hat = <double>[
    501.3,
    209.4,
    522.7,
    211.1,
    544.2,
    218.5,
    558.2,
    227.6,
    570.6,
    240.0,
    579.7,
    254.0,
    587.9,
    273.8,
    594.5,
    304.3,
    596.2,
    324.1,
    595.3,
    326.6,
    591.2,
    325.8,
    581.3,
    329.1,
    575.5,
    317.5,
    567.3,
    306.8,
    565.6,
    288.6,
    560.7,
    277.1,
    556.6,
    271.3,
    555.7,
    273.8,
    558.2,
    285.3,
    558.2,
    296.9,
    550.8,
    287.0,
    538.4,
    274.6,
    522.7,
    262.2,
    505.4,
    251.5,
    492.2,
    244.9,
    469.1,
    236.7,
    450.1,
    232.5,
    436.1,
    231.7,
    455.9,
    221.0,
    468.3,
    216.0,
    482.3,
    211.9,
  ];
  static const _brim = <double>[
    419.6,
    239.1,
    445.2,
    240.0,
    478.2,
    248.2,
    502.1,
    258.9,
    526.9,
    275.4,
    547.5,
    295.2,
    554.9,
    305.1,
    559.0,
    313.4,
    559.0,
    329.9,
    555.7,
    341.4,
    552.4,
    347.2,
    550.8,
    348.0,
    537.6,
    331.5,
    519.4,
    314.2,
    494.7,
    296.1,
    478.2,
    287.0,
    462.5,
    280.4,
    441.1,
    273.8,
    419.6,
    270.5,
    395.7,
    269.7,
    393.2,
    267.2,
    393.2,
    260.6,
    400.6,
    248.2,
    408.1,
    242.4,
  ];
  static const _pompom = Offset(594.1, 353.0);
  static const _pompomRadius = 21.4;

  static const _seat = Offset(480, 300);
  static const _grow = 1.06;
  static const _lift = 14.0;

  static Path _smooth(List<double> p) {
    // A closed curve through the midpoints of the traced outline.
    final n = p.length ~/ 2;
    Offset at(int i) => Offset(p[(i % n) * 2], p[(i % n) * 2 + 1]);
    Offset mid(int i) => Offset.lerp(at(i), at(i + 1), .5)!;
    final path = Path()..moveTo(mid(0).dx, mid(0).dy);
    for (var i = 1; i <= n; i++) {
      final c = at(i);
      final m = mid(i);
      path.quadraticBezierTo(c.dx, c.dy, m.dx, m.dy);
    }
    return path..close();
  }

  /// Paints the hat in a square of [extent], as [paint] does.
  void paintIn(Canvas canvas, double extent) {
    const c = _unit / 2;
    canvas.save();
    canvas.translate(extent / 2, extent / 2);
    canvas.scale(extent * fill / (_unit * 0.5));
    canvas.translate(-c, -c);
    // The official mane rises a little higher than the draft's: the hat
    // sits a touch higher and larger so that its brim still covers it.
    canvas.translate(_seat.dx, _seat.dy);
    canvas.scale(_grow);
    canvas.translate(-_seat.dx, -_seat.dy - _lift);
    // A thin ebony outline keeps the ivory trim apart from the ivory mane,
    // like the gaps in the drawing itself.
    final outline = Paint()
      ..color = LowEndBrand.palette.brand
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeJoin = StrokeJoin.round;
    final red = Paint()..color = LowEndBrand.santaRed;
    final trim = Paint()..color = LowEndBrand.palette.mark;
    final cap = _smooth(_hat);
    final brim = _smooth(_brim);
    for (final (shape, colour) in [(cap, red), (brim, trim)]) {
      canvas.drawPath(shape, outline);
      canvas.drawPath(shape, colour);
    }
    canvas.drawCircle(_pompom, _pompomRadius, outline);
    canvas.drawCircle(_pompom, _pompomRadius, trim);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) => paintIn(canvas, size.shortestSide);

  @override
  bool shouldRepaint(SantaHatPainter oldDelegate) => oldDelegate.fill != fill;
}
