import 'package:material_ui/material_ui.dart';

import 'brand.dart';

/// A holiday on which the lion inside the app wears a small detail (decided
/// on 1 and 2 December 2026, from Luigi's handoff). Only the startup lion and
/// the About logo: the launcher icon never changes, because swapping it can
/// remove the app from the Home screen on some launchers. FestiveSplash.kt
/// and web/index.html keep the same calendar for the splash before Flutter.
enum Festivity {
  /// 31 December and 1 January: golden stars and the new year.
  newYear,

  /// From the Sunday before Shrove Tuesday to Shrove Tuesday: a mask.
  carnival,

  /// 13 and 14 February: a heart.
  valentine,

  /// Easter Sunday and Easter Monday: an egg.
  easter,

  /// 30 and 31 October: a pumpkin.
  halloween,

  /// 24 to 29 December: the Santa hat (Luigi, 24 December 2026: it was
  /// 24 to 26).
  christmas,
}

/// Western (Gregorian) Easter Sunday of [year], at midnight UTC (the
/// anonymous Gregorian algorithm, Meeus/Jones/Butcher).
DateTime easterSunday(int year) {
  final a = year % 19;
  final b = year ~/ 100;
  final c = year % 100;
  final d = b ~/ 4;
  final e = b % 4;
  final f = (b + 8) ~/ 25;
  final g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4;
  final k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final month = (h + l - 7 * m + 114) ~/ 31;
  final day = (h + l - 7 * m + 114) % 31 + 1;
  return DateTime.utc(year, month, day);
}

/// The holiday of [now], by the phone's own date, or null on every other
/// day. When Carnival meets Valentine's Day, 14 February goes to the heart
/// and 13 February to the mask.
Festivity? festivityOn(DateTime now) {
  final month = now.month;
  final day = now.day;
  final fromEaster = DateTime.utc(
    now.year,
    month,
    day,
  ).difference(easterSunday(now.year)).inDays;
  if ((month == 12 && day == 31) || (month == 1 && day == 1)) {
    return Festivity.newYear;
  }
  if (month == 2 && day == 14) return Festivity.valentine;
  // Shrove Tuesday is 47 days before Easter.
  if (fromEaster >= -49 && fromEaster <= -47) return Festivity.carnival;
  if (month == 2 && day == 13) return Festivity.valentine;
  if (fromEaster == 0 || fromEaster == 1) return Festivity.easter;
  if (month == 10 && day >= 30) return Festivity.halloween;
  if (month == 12 && day >= 24 && day <= 29) return Festivity.christmas;
  return null;
}

/// The year the New Year stars celebrate: 31 December already shows the
/// coming one, so both days show the same.
int newYearOf(DateTime now) => now.month == 12 ? now.year + 1 : now.year;

/// The years whose number the splash before Flutter can show (Android 13+
/// and the web app need a picture made in advance, by
/// tool/make_icons_test.dart). Other years show the stars alone there; the
/// Flutter lion always writes the year. Add the next years before they come.
const newYearSplashYears = [2027, 2028];

/// Paints the detail of [festivity] on the lion drawn by
/// tool/make_icons_test.dart, whose height is [fill] of the square it is
/// painted in (0.5 for `assets/brand/mark.png` and the splash, 0.8 for the
/// logo). With [year], the New Year stars come with that year beside the
/// lion. The shapes are in the 864-unit square of the mark, where the lion
/// is 432 units tall, and stay inside the circle that Android 12+ keeps of
/// its splash icon. Redrawn on the official lion from the drafts of Luigi's
/// handoff (Low-End-Easter-Egg-Handoff.zip, 2 December 2026).
class FestivePainter extends CustomPainter {
  const FestivePainter(this.festivity, {this.fill = 0.5, this.year});

  final Festivity festivity;
  final double fill;
  final int? year;

  static const _unit = 864.0;

  /// Paints the detail in a square of [extent], as [paint] does.
  void paintIn(Canvas canvas, double extent) {
    if (festivity == Festivity.christmas) {
      SantaHatPainter(fill: fill).paintIn(canvas, extent);
      return;
    }
    const c = _unit / 2;
    canvas.save();
    canvas.translate(extent / 2, extent / 2);
    canvas.scale(extent * fill / (_unit * 0.5));
    canvas.translate(-c, -c);
    switch (festivity) {
      case Festivity.newYear:
        _stars(canvas);
        if (year case final year?) _year(canvas, year);
      case Festivity.carnival:
        _mask(canvas);
      case Festivity.valentine:
        _heart(canvas);
      case Festivity.easter:
        _egg(canvas);
      case Festivity.halloween:
        _pumpkin(canvas);
      case Festivity.christmas:
        break;
    }
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) => paintIn(canvas, size.shortestSide);

  @override
  bool shouldRepaint(FestivePainter oldDelegate) =>
      oldDelegate.festivity != festivity ||
      oldDelegate.fill != fill ||
      oldDelegate.year != year;

  // A four-pointed sparkle with curved sides.
  static Path _sparkle(Offset c, double r) {
    final k = r * .16;
    return Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + k, c.dy - k, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + k, c.dy + k, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - k, c.dy + k, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - k, c.dy - k, c.dx, c.dy - r)
      ..close();
  }

  static void _stars(Canvas canvas) {
    final gold = Paint()..color = LowEndBrand.festiveGold;
    for (final (centre, radius) in [
      (const Offset(548, 206), 32.0),
      (const Offset(594, 254), 26.0),
      (const Offset(612, 312), 17.0),
    ]) {
      canvas.drawPath(_sparkle(centre, radius), gold);
    }
  }

  // The number's size in mark units (about 17 dp on the startup lion), not
  // a text size of the app: it is part of the drawing.
  static const _yearHeight = 52.0;

  static void _year(Canvas canvas, int year) {
    final text = TextPainter(
      text: TextSpan(
        text: '$year',
        style: const TextStyle(
          fontFamily: 'Edwin',
          fontWeight: FontWeight.w700,
          fontSize: _yearHeight,
          height: 1,
          color: LowEndBrand.festiveGold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    // Beside the neck, under the stars, inside the splash circle.
    text.paint(canvas, Offset(578, 452 - text.height / 2));
    text.dispose();
  }

  // A closed curve through the midpoints of [p], pairs of mark units.
  static Path _smooth(List<double> p) {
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

  // A Venetian half mask over the lion's eye, whose opening leaves the eye
  // of the official drawing as it is.
  static const _maskOutline = <double>[
    330, 328, 338, 306, 356, 292, 382, 284, 412, 284, 436, 280, //
    452, 270, 462, 258, 462, 282, 454, 304, 438, 324, 414, 338, //
    390, 344, 362, 344, 342, 340,
  ];
  static const _maskOpening = <double>[
    362, 330, 368, 306, 388, 290, 416, 290, 442, 302, 428, 318, //
    402, 330, 378, 334,
  ];

  static void _mask(Canvas canvas) {
    final outline = _smooth(_maskOutline);
    final opening = _smooth(_maskOpening);
    final mask = Path.combine(PathOperation.difference, outline, opening);
    // An ebony edge outside only, to part the mask from the ivory mane;
    // the opening leaves the eye and the face around it untouched.
    canvas.drawPath(
      outline,
      Paint()
        ..color = LowEndBrand.palette.brand
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(mask, Paint()..color = LowEndBrand.festiveWine);
    final trim = Paint()
      ..color = LowEndBrand.bronze
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(outline, trim);
    canvas.drawPath(opening, trim);
  }

  static void _heart(Canvas canvas) {
    const left = 234.0, top = 252.0, w = 82.0, h = 72.0;
    Offset at(double x, double y) => Offset(left + x * w, top + y * h);
    final p = [
      at(.5, .26),
      at(.5, .04),
      at(.2, -.04),
      at(.06, .14),
      at(-.08, .32),
      at(.02, .58),
      at(.5, 1),
      at(.98, .58),
      at(1.08, .32),
      at(.94, .14),
      at(.8, -.04),
      at(.5, .04),
      at(.5, .26),
    ];
    final heart = Path()..moveTo(p[0].dx, p[0].dy);
    for (var i = 1; i < p.length; i += 3) {
      heart.cubicTo(
        p[i].dx,
        p[i].dy,
        p[i + 1].dx,
        p[i + 1].dy,
        p[i + 2].dx,
        p[i + 2].dy,
      );
    }
    canvas.drawPath(heart..close(), Paint()..color = LowEndBrand.santaRed);
  }

  static void _egg(Canvas canvas) {
    const cx = 520.0, top = 500.0, bottom = 612.0, a = 44.0;
    const h = bottom - top;
    final egg = Path()
      ..moveTo(cx, top)
      ..cubicTo(cx + a * .78, top, cx + a, top + h * .42, cx + a, top + h * .62)
      ..cubicTo(cx + a, top + h * .88, cx + a * .56, bottom, cx, bottom)
      ..cubicTo(
        cx - a * .56,
        bottom,
        cx - a,
        top + h * .88,
        cx - a,
        top + h * .62,
      )
      ..cubicTo(cx - a, top + h * .42, cx - a * .78, top, cx, top)
      ..close();
    canvas.drawPath(egg, Paint()..color = LowEndBrand.festiveSage);
    // A zigzag band across the middle, cut to the egg.
    const teeth = 4, depth = 13.0, band = 16.0, y = top + h * .5;
    final zigzag = Path()..moveTo(cx - a - 4, y);
    for (var i = 0; i <= teeth * 2; i++) {
      zigzag.lineTo(
        cx - a - 4 + i * (2 * a + 8) / (teeth * 2),
        y + (i.isOdd ? -depth : 0),
      );
    }
    for (var i = teeth * 2; i >= 0; i--) {
      zigzag.lineTo(
        cx - a - 4 + i * (2 * a + 8) / (teeth * 2),
        y + band + (i.isOdd ? -depth : 0),
      );
    }
    canvas.save();
    canvas.clipPath(egg);
    canvas.drawPath(zigzag..close(), Paint()..color = LowEndBrand.festiveGold);
    canvas.restore();
  }

  static void _pumpkin(Canvas canvas) {
    const cx = 521.0, cy = 570.0, w = 112.0, h = 84.0;
    final orange = Paint()..color = LowEndBrand.festivePumpkin;
    final ebony = Paint()..color = LowEndBrand.palette.brand;
    // The stem, then three lobes, parted by thin dark ribs.
    canvas.drawPath(
      Path()
        ..moveTo(cx - 6, cy - h / 2 + 6)
        ..quadraticBezierTo(cx - 6, cy - h / 2 - 16, cx + 6, cy - h / 2 - 24)
        ..lineTo(cx + 12, cy - h / 2 - 18)
        ..quadraticBezierTo(cx + 5, cy - h / 2 - 10, cx + 6, cy - h / 2 + 6)
        ..close(),
      orange,
    );
    final rib = Paint()
      ..color = Color.lerp(LowEndBrand.festivePumpkin, LowEndBrand.ebony, .45)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    for (final dx in [-w * .22, w * .22]) {
      final lobe = Rect.fromCenter(
        center: Offset(cx + dx, cy),
        width: w * .56,
        height: h,
      );
      canvas.drawOval(lobe, orange);
    }
    final middle = Rect.fromCenter(
      center: Offset(cx, cy),
      width: w * .5,
      height: h,
    );
    canvas.drawOval(middle, orange);
    canvas.drawOval(middle, rib);
    // The carved face: two eyes, a nose and a grin.
    Path triangle(Offset a, Offset b, Offset c) => Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..close();
    for (final side in [-1.0, 1.0]) {
      final x = cx + side * 26;
      canvas.drawPath(
        triangle(
          Offset(x, cy - 18),
          Offset(x - 9, cy - 3),
          Offset(x + 9, cy - 3),
        ),
        ebony,
      );
    }
    canvas.drawPath(
      triangle(
        Offset(cx, cy - 4),
        Offset(cx - 5, cy + 4),
        Offset(cx + 5, cy + 4),
      ),
      ebony,
    );
    final grin = Path()..moveTo(cx - 32, cy + 10);
    for (var i = 1; i <= 8; i++) {
      final x = cx - 32 + i * 8;
      grin.lineTo(
        x,
        cy + 10 + (i.isOdd ? 7 : 0) + 4 * (1 - ((x - cx) / 32).abs()),
      );
    }
    grin.quadraticBezierTo(cx, cy + 46, cx - 32, cy + 10);
    canvas.drawPath(grin..close(), ebony);
  }
}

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
