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

  static Path get _body => Path()
    ..moveTo(378, 276)
    ..cubicTo(384, 222, 434, 196, 490, 198)
    ..cubicTo(546, 200, 584, 236, 598, 288)
    ..lineTo(576, 294)
    ..cubicTo(562, 262, 538, 248, 510, 250)
    ..close();

  static final _brim = RRect.fromRectAndRadius(
    Rect.fromCenter(center: Offset.zero, width: 146, height: 32),
    const Radius.circular(16),
  );

  static const _brimCentre = Offset(442, 271);
  static const _brimTurn = -0.16;
  static const _pompom = Offset(592, 304);
  static const _pompomRadius = 20.0;

  /// Paints the hat in a square of [extent], as [paint] does.
  void paintIn(Canvas canvas, double extent) {
    const c = _unit / 2;
    canvas.save();
    canvas.translate(extent / 2, extent / 2);
    canvas.scale(extent * fill / (_unit * 0.5));
    canvas.translate(-c, -c);
    // A thin ebony outline keeps the ivory trim apart from the ivory mane,
    // like the gaps in the drawing itself.
    final outline = Paint()
      ..color = LowEndBrand.palette.brand
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeJoin = StrokeJoin.round;
    final red = Paint()..color = LowEndBrand.ffmRed;
    final trim = Paint()..color = LowEndBrand.palette.mark;
    final body = _body;
    canvas.drawPath(body, outline);
    canvas.drawPath(body, red);
    canvas.save();
    canvas.translate(_brimCentre.dx, _brimCentre.dy);
    canvas.rotate(_brimTurn);
    canvas.drawRRect(_brim, outline);
    canvas.drawRRect(_brim, trim);
    canvas.restore();
    canvas.drawCircle(_pompom, _pompomRadius, outline);
    canvas.drawCircle(_pompom, _pompomRadius, trim);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) => paintIn(canvas, size.shortestSide);

  @override
  bool shouldRepaint(SantaHatPainter oldDelegate) => oldDelegate.fill != fill;
}
