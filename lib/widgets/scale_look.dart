import 'package:material_ui/material_ui.dart';

/// How a scale in the first row under the circle is drawn, the same for the
/// tempo of the metronome and the cents of the tuner: ticks that stand on a
/// thin axis, their numbers under it, and a mark over them, a drop.
abstract final class ScaleLook {
  /// Where the ticks stand, from the top of the row.
  static const base = 31.0;

  /// The top of the numbers.
  static const numbersTop = base + 4;

  /// The heights of the ticks: numbered, halfway, and the smallest.
  static const tall = 20.0;
  static const middle = 14.0;
  static const small = 8.0;

  /// The mark's round head: its radius, and where its centre is.
  static const head = 8.0;
  static const headY = 5.0;

  /// The height of the scale: as the text grows, so do the numbers.
  static double height(TextScaler scaler) {
    final grown = numbersTop + scaler.scale(22);
    return grown > 60 ? grown : 60;
  }

  /// How much of the scale shows at [x] of [width]: it fades towards the ends,
  /// because it goes on past them.
  static double shown(double x, double width) =>
      ((width / 2 - (x - width / 2).abs()) / (width * 0.2)).clamp(0.0, 1.0);

  /// The same for a number: it fades only in the last few pixels, as it
  /// comes in or goes, so that every number that can be read is as clear
  /// as text must be (4.5:1), not faded with the ticks around it.
  static double shownNumber(double x, double width) =>
      ((width / 2 - (x - width / 2).abs()) / (width * 0.06)).clamp(0.0, 1.0);

  static void axis(Canvas canvas, double from, double to, Color color) =>
      canvas.drawRect(
        Rect.fromLTRB(from, base - 1, to, base + 1),
        Paint()..color = color,
      );

  static void tick(Canvas canvas, double x, double height, Color color) {
    final half = height == tall ? 1.0 : 0.75;
    canvas.drawRect(
      Rect.fromLTRB(x - half, base - height, x + half, base + 1),
      Paint()..color = color,
    );
  }

  static void number(
    Canvas canvas,
    double x,
    String text,
    TextStyle style,
    TextScaler scaler,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    painter.paint(canvas, Offset(x - painter.width / 2, numbersTop));
    painter.dispose();
  }

  /// A drop, as the pin of a map: its tip is on the axis, at the exact value.
  static void mark(Canvas canvas, double x, Color color) {
    const tip = base + 2;
    canvas.drawPath(
      Path()
        ..moveTo(x - head, headY)
        ..arcToPoint(
          Offset(x + head, headY),
          radius: const Radius.circular(head),
        )
        ..cubicTo(x + head, 12, x + 1.6, 22, x + 0.7, tip - 0.6)
        ..quadraticBezierTo(x, tip + 0.6, x - 0.7, tip - 0.6)
        ..cubicTo(x - 1.6, 22, x - head, 12, x - head, headY)
        ..close(),
      Paint()..color = color,
    );
  }
}
