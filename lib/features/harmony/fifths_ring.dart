/// The ring of the Harmony circle as it is painted: its segments, the
/// cards of C♯/D♭ and F♯/G♭ and their swap, and the tonic's dot.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/dial.dart';

/// The shades of the ring's segments beyond the theme's own (ivory for the
/// root sounding, a second ivory for the rest of its chord), shared with the
/// legend, and the measures of its cards.
abstract final class RingShades {
  /// A note that recedes into the disc.
  static Color receded(ColorScheme colors, Color disc) =>
      Color.lerp(disc, colors.surface, 0.6)!;

  /// How far the card behind sticks out of the ring, in dp.
  static const card = 18.0;

  /// How far a card is pulled out at most while two of them trade places,
  /// in dp.
  static const swapPull = 22.0;

  /// How wide the card behind is, against the one in front.
  static const cardWidth = 0.92;

  /// The radius of the dot on the tonic, as the playing dot of the tab bar.
  static const tonicDot = 2.5;

  /// How far the dot on the tonic sits in from the outer edge, in dp.
  static const tonicDotInset = 7.0;
}

/// What moves on the ring while [FifthsPainter] paints it.
abstract interface class RingMotion {
  /// How long the cards take to trade places.
  static const swapTime = Duration(milliseconds: 280);

  /// 0 to 1 while the cards of [swapping] trade places.
  Animation<double> get swap;
  int? get swapping;

  /// The name coming to the front, and the one going behind.
  (String, String) get swapNames;
}

/// The ring of twelve segments: the root playing lit, the rest of a chord
/// in a second ivory; under C♯ and F♯, the tab
/// of the card with their other name.
class FifthsPainter extends CustomPainter {
  FifthsPainter({
    required this.motion,
    required this.tonic,
    required this.nameStyle,
    required this.textScaler,
    required this.onActiveFill,
    required this.order,
    required this.playing,
    required this.chord,
    required this.receding,
    required this.chosen,
    required this.tabs,
    required this.colors,
    required this.disc,
    required this.activeFill,
    required this.tonicMark,
  }) : super(repaint: motion.swap);

  final RingMotion motion;

  /// The key's tonic in a progression, marked by a small bronze dot.
  final int? tonic;
  final TextStyle nameStyle;
  final TextScaler textScaler;
  final Color onActiveFill;
  final List<int> order;
  final int? playing;

  /// The other notes of the chord sounding, in the softer active colour.
  final Set<int> chord;

  /// The notes that recede into the disc (still there to be touched).
  final Set<int> receding;

  /// The note outlined while nothing sounds, or null.
  final int? chosen;

  /// The notes with a tab sticking out: C♯ and F♯, when they may be written
  /// the other way.
  final Set<int> tabs;
  final ColorScheme colors;
  final Color disc;
  final Color activeFill;

  /// The tonic's dot on a note that is not sounding.
  final Color tonicMark;

  @override
  void paint(Canvas canvas, Size size) {
    final dial = DialGeometry(size);
    const step = math.pi / 6;
    const sweep = step - DialGeometry.gap;
    for (var i = 0; i < 12; i++) {
      final pc = order[i];
      final angle = i * step;
      final fill = playing == pc
          ? activeFill
          : chord.contains(pc)
          ? colors.secondary
          : receding.contains(pc)
          ? RingShades.receded(colors, disc)
          : colors.outlineVariant;
      // The card behind is the same card as the one in front: same colour.
      final back = fill;
      if (motion.swapping == pc && motion.swap.value < 1) {
        _paintSwap(canvas, dial, angle, sweep, fill, back);
        continue;
      }
      if (tabs.contains(pc)) {
        // The card behind: a little narrower, peeking out past the circle.
        _card(
          canvas,
          dial,
          angle,
          sweep * RingShades.cardWidth,
          RingShades.card,
          back,
        );
      }
      _front(canvas, dial, pc, angle - sweep / 2, sweep, fill);
      if (pc == tonic) {
        // On the segment's axis, near the outer edge, away from the name,
        // as an hour mark on a clock; in the dark ink on the notes sounding.
        canvas.drawCircle(
          _at(dial, angle, dial.ringOuter - RingShades.tonicDotInset),
          RingShades.tonicDot,
          Paint()
            ..color = fill == activeFill
                ? onActiveFill
                : fill == colors.secondary
                ? colors.onSecondary
                : tonicMark,
        );
      }
    }
  }

  /// The segment of [pc] with its edge; a wider one, in the colour of what
  /// is active, round the note chosen while nothing sounds.
  void _front(
    Canvas canvas,
    DialGeometry dial,
    int pc,
    double start,
    double sweep,
    Color fill,
  ) {
    dial.paintSegment(
      canvas,
      startAngle: start,
      sweep: sweep,
      color: fill,
      border: colors.outline,
    );
    if (pc == chosen) {
      dial.paintSegment(
        canvas,
        startAngle: start,
        sweep: sweep,
        color: activeFill,
        stroke: 3.5,
        inner: dial.ringInner + 2,
        outer: dial.ringOuter - 2,
      );
    }
  }

  Offset _at(DialGeometry dial, double angle, double r) =>
      dial.center + Offset(math.sin(angle), -math.cos(angle)) * r;

  /// A card [width] radians wide centred on [angle], moved [out] dp out of
  /// the ring along its middle, with [name] on it when given.
  void _card(
    Canvas canvas,
    DialGeometry dial,
    double angle,
    double width,
    double out,
    Color fill, {
    String? name,
    Color? ink,
  }) {
    canvas.save();
    final shift = Offset(math.sin(angle), -math.cos(angle)) * out;
    canvas.translate(shift.dx, shift.dy);
    dial.paintSegment(
      canvas,
      startAngle: angle - width / 2,
      sweep: width,
      color: fill,
      border: colors.outline,
    );
    if (name != null) {
      final text = TextPainter(
        text: TextSpan(
          text: name,
          style: nameStyle.copyWith(color: ink),
        ),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout();
      text.paint(
        canvas,
        dial.ringPoint(angle) - Offset(text.width / 2, text.height / 2),
      );
      text.dispose();
    }
    canvas.restore();
  }

  /// The two cards of C♯/D♭ or F♯/G♭ trading places: the one behind is
  /// pulled out, laid on top and pushed in; the other slides behind.
  void _paintSwap(
    Canvas canvas,
    DialGeometry dial,
    double angle,
    double sweep,
    Color fill,
    Color back,
  ) {
    final t = motion.swap.value;
    final (comes, goes) = motion.swapNames;
    // Pulled out no farther than the row under the dial: on a short screen
    // the chord row starts a few dp below the tabs.
    final pull = math.min(dial.ringWidth * 0.8, RingShades.swapPull);
    const peek = RingShades.card;
    final narrow = sweep * RingShades.cardWidth;
    final ink = fill == activeFill
        ? onActiveFill
        : fill == colors.secondary
        ? colors.onSecondary
        : colors.onSurface;
    if (t < 0.5) {
      final p = Curves.easeInOut.transform(t * 2);
      _card(
        canvas,
        dial,
        angle,
        narrow,
        peek + (pull - peek) * p,
        back,
        name: comes,
        ink: ink,
      );
      _card(canvas, dial, angle, sweep, 0, fill, name: goes, ink: ink);
    } else {
      final p = Curves.easeInOut.transform(t * 2 - 1);
      _card(
        canvas,
        dial,
        angle,
        sweep + (narrow - sweep) * p,
        peek * p,
        Color.lerp(fill, back, p)!,
        name: goes,
        ink: ink,
      );
      _card(
        canvas,
        dial,
        angle,
        narrow + (sweep - narrow) * p,
        pull * (1 - p),
        Color.lerp(back, fill, p)!,
        name: comes,
        ink: ink,
      );
    }
  }

  @override
  bool shouldRepaint(FifthsPainter old) =>
      !listEquals(old.order, order) ||
      old.playing != playing ||
      old.chosen != chosen ||
      old.tonic != tonic ||
      !setEquals(old.chord, chord) ||
      !setEquals(old.receding, receding) ||
      !setEquals(old.tabs, tabs) ||
      old.colors != colors ||
      old.disc != disc ||
      old.activeFill != activeFill ||
      old.tonicMark != tonicMark ||
      old.onActiveFill != onActiveFill ||
      old.nameStyle != nameStyle ||
      old.textScaler != textScaler;
}

/// The touch area and name of one segment; the segment itself is painted
/// by [FifthsPainter]. One name only, in one of two inks: dark on the
/// notes sounding, ivory on the rest; bold for the root sounding.
