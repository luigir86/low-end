import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/style.dart';
import 'flip_detector.dart';
import 'section_float.dart';

/// The round dial at the heart of every section: the strobe of the tuner,
/// the circle of fifths of the harmony, the beats of the metronome. One
/// geometry and one place on screen for all three, so moving between tabs
/// the circle stays put and only what is drawn in it changes.
class DialGeometry {
  DialGeometry(Size size)
    : center = size.center(Offset.zero),
      radius = size.shortestSide / 2;

  final Offset center;

  /// Radius of the whole dial, its background disc.
  final double radius;

  /// The ring where each section draws its segments, between [ringInner]
  /// and [ringOuter].
  double get ringOuter => radius * 0.97;
  double get ringInner => radius * 0.55;

  /// The hub as a fraction of the dial: its diameter over the dial's. The
  /// same on every tab (about 85 dp on a 360 dp phone), so that moving
  /// between them the middle stays the same size.
  static const hubFraction = 0.52;

  /// The plain centre, where the note or the tempo goes.
  double get hub => radius * hubFraction;

  /// The gap left between neighbouring segments, in radians.
  static const gap = 0.06;

  /// Paints the background disc and the hub.
  void paintBase(Canvas canvas, {required Color disc, required Color hub}) {
    canvas.drawCircle(center, radius, Paint()..color = disc);
    canvas.drawCircle(center, this.hub, Paint()..color = hub);
  }

  /// Width of the edge drawn round every segment, see [paintSegment].
  static const edgeWidth = 1.5;

  /// Paints one ring segment from [startAngle] (0 is the top, clockwise)
  /// across [sweep] radians, between radii [inner] and [outer] (the whole
  /// ring by default). With a [border], an edge of that colour goes round
  /// it. The dials give every segment the same edge, lit or off (the
  /// theme's outline, at least 3:1 on the disc): a segment that is off
  /// keeps a soft fill, so that the lit ones stand out by their colour, and
  /// the edge keeps the shape of each one visible. [corner] is the radius of
  /// the outer corners in dp, where the dial's own ([cornerMax]) would look
  /// too sharp or too round for the size of its segments.
  void paintSegment(
    Canvas canvas, {
    required double startAngle,
    required double sweep,
    required Color color,
    double? inner,
    double? outer,
    double? stroke,
    Color? border,
    double? corner,
  }) {
    final rIn = inner ?? ringInner, rOut = outer ?? ringOuter;
    final start = startAngle - math.pi / 2;
    final Path path;
    if (sweep >= 2 * math.pi - 1e-6) {
      // A whole ring, with no gap (a bar of one beat): two circles.
      path = Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(Rect.fromCircle(center: center, radius: rOut))
        ..addOval(Rect.fromCircle(center: center, radius: rIn));
    } else {
      path = roundedSegment(start, sweep, rIn, rOut, corner: corner);
    }
    final paint = Paint()..color = color;
    // With a [stroke] width, only the outline.
    if (stroke != null) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeJoin = StrokeJoin.round;
    }
    canvas.drawPath(path, paint);
    if (border != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = edgeWidth
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  /// The corner radius of every segment, at most, as a fraction of the
  /// ring's thickness and in dp; and as a fraction of the segment's shorter
  /// side, so that a small block of the strobe stays a block. Soft, but
  /// still a slice of the ring (10 December 2026).
  static const cornerFraction = 0.10;
  static const cornerMax = 6.0;
  static const cornerOfSide = 0.2;

  /// The same limit for a corner asked for: nearly half the side is a pill.
  static const askedCornerOfSide = 0.4;

  /// The corners towards the centre, as a fraction of the outer ones:
  /// smaller, so that the inner edge reads as one circle.
  static const innerCorner = 0.7;

  /// A ring segment with rounded corners, from angle [a0] (0 is the right,
  /// as for [Canvas]) across [sweep], between radii [rIn] and [rOut].
  Path roundedSegment(
    double a0,
    double sweep,
    double rIn,
    double rOut, {
    double? corner,
  }) {
    final a1 = a0 + sweep;
    final side = math.min(rOut - rIn, rIn * sweep);
    final cOut = corner == null
        ? math.min(
            math.min((rOut - rIn) * cornerFraction, cornerMax),
            side * cornerOfSide,
          )
        : math.min(corner, side * askedCornerOfSide);
    final cIn = cOut * innerCorner;
    Offset at(double r, double a) =>
        center + Offset(math.cos(a), math.sin(a)) * r;
    final dOut = cOut / rOut, dIn = cIn / rIn;
    final first = at(rOut, a0 + dOut);
    final path = Path()..moveTo(first.dx, first.dy);
    // Each corner is a curve that touches both edges, with its control
    // point on the sharp corner it replaces.
    void round(Offset via, Offset to) =>
        path.quadraticBezierTo(via.dx, via.dy, to.dx, to.dy);
    void line(Offset to) => path.lineTo(to.dx, to.dy);
    path.arcTo(
      Rect.fromCircle(center: center, radius: rOut),
      a0 + dOut,
      sweep - 2 * dOut,
      false,
    );
    round(at(rOut, a1), at(rOut - cOut, a1));
    line(at(rIn + cIn, a1));
    round(at(rIn, a1), at(rIn, a1 - dIn));
    path.arcTo(
      Rect.fromCircle(center: center, radius: rIn),
      a1 - dIn,
      -(sweep - 2 * dIn),
      false,
    );
    round(at(rIn, a0), at(rIn + cIn, a0));
    line(at(rOut - cOut, a0));
    round(at(rOut, a0), first);
    return path..close();
  }

  /// Where the middle of a segment centred on [angle] sits (0 is the top,
  /// clockwise).
  Offset ringPoint(double angle) {
    final r = (ringInner + ringOuter) / 2;
    return center + Offset(math.sin(angle), -math.cos(angle)) * r;
  }

  /// Which of [count] equal segments, the first one centred at the top, the
  /// point [at] falls in, by its angle alone.
  int segmentAt(Offset at, int count) {
    final d = at - center;
    final turn = math.atan2(d.dx, -d.dy) / (2 * math.pi);
    return (turn * count).round() % count;
  }

  /// Thickness of the ring.
  double get ringWidth => ringOuter - ringInner;
}

/// Lays out a section around its dial, the same way on every tab: the dial
/// at the top, then three rows, each the same height and in the
/// same place whatever the section, so moving between tabs only what is
/// inside them changes.
class DialLayout extends StatelessWidget {
  const DialLayout({
    super.key,
    required this.dial,
    this.header = const SizedBox.shrink(),
    required this.upper,
    required this.lower,
    this.dialOverlay,
    this.headerSheet,
    this.headerBleed = 0,
  });

  /// How far [header] and [headerSheet] reach into the screen's side
  /// margin, in portrait: Harmony's arrows ‹ › keep a full touch there and
  /// leave the room to the bars.
  final double headerBleed;

  /// The side margin of the page.
  static const _margin = 16.0;

  /// What may open upwards from the first row, over the bottom of the dial
  /// but never over its hub: Harmony's bars, all at once (RF-ARM-25).
  /// Portrait only. It gets the width of the rows and the height from just
  /// under the hub to the bottom of the first row; only what it puts there
  /// takes touches.
  final Widget? headerSheet;

  /// Room left between the hub and [headerSheet], so that the hub's edge
  /// stays in sight.
  static const sheetHubGap = 8.0;

  final Widget dial;

  /// Touch areas laid over the dial that may stick out of its square, above
  /// and below: Harmony's tabs under C♯ and F♯. It gets the dial's width
  /// and [overlayBleed] more height on each side, the dial's square in the
  /// middle; only what it puts there takes touches.
  final Widget? dialOverlay;

  /// How far [dialOverlay] reaches above and below the dial's square.
  static const overlayBleed = 48.0;

  /// The first row under the dial: the metronome's tempo scale, the chords of
  /// Harmony's progression, the Player's strip, the tuner's cents scale (or
  /// its messages).
  final Widget header;

  /// The second row: the time signature and what fills the beat, Harmony's
  /// mode, tempo and style, the Player's passage and speed, the tuner's
  /// instrument.
  final Widget upper;

  /// The third row: TAP with − and + beside it, the chord or the progression, the
  /// track and REC, the tuner's reference A.
  final Widget lower;

  /// Largest dial, on tablets.
  static const _maxSize = 420.0;

  /// The height of each of the three rows, spacing included: the same for
  /// all, so that every tab is a dial and three equal rows whatever is in
  /// them (or nothing, as Harmony's first row in Chord mode). With large
  /// text a row grows and the screen scrolls.
  static const rowHeight = LowEndShape.controlRowHeight;

  /// Between two rows. Their buttons and fields are 56 dp in a 64 dp row,
  /// so 12 dp here shows 20 dp between them.
  static const _rowGap = 12.0;

  /// Under the last row, above the tabs (the shell adds its own 8 dp):
  /// the last buttons are as far from the tabs as from the row above.
  static const _bottomGap = 8.0;

  /// Keep the three rows aligned when enlarged captions need more room.
  static double rowExtentOf(BuildContext context) => _rowExtent(context);

  static double _rowExtent(BuildContext context) =>
      math.max(rowHeight, MediaQuery.textScalerOf(context).scale(rowHeight));

  Widget _row(
    BuildContext context,
    int index,
    Widget row,
    Axis axis, {
    double bleed = 0,
  }) {
    final extent = _rowExtent(context);
    // Each row a layer of its own: a clock or a scale that changes in one
    // row does not paint the others again.
    final content = Center(
      child: RepaintBoundary(child: SectionFloat.row(context, row, axis: axis)),
    );
    return ConstrainedBox(
      key: rowKeys[index],
      constraints: BoxConstraints(
        minHeight: rowHeight,
        maxWidth: _maxSize + 2 * bleed,
      ),
      child: extent > rowHeight
          ? ConstrainedBox(
              constraints: BoxConstraints(minHeight: extent),
              child: content,
            )
          : content,
    );
  }

  /// The same row boxes can be measured on every instrument.
  static const rowKeys = [
    ValueKey('dialHeaderRow'),
    ValueKey('dialUpperRow'),
    ValueKey('dialLowerRow'),
  ];

  /// Landscape: the screen is wider than tall. The dial then sits on the
  /// left, next to the tab rail, and the three rows form a column on its
  /// right, at least [columnMinWidth] wide.
  static bool isLandscape(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width > size.height;
  }

  static const columnMinWidth = 320.0;

  /// Marks the box of the dial, for tests.
  static const dialKey = ValueKey('dial');

  /// The smallest dial in landscape, when the screen is too narrow for both.
  static const _minLandscapeDial = 160.0;

  /// Room kept above the rows for the settings button, in the corner.
  static const _cornerRoom = 56.0;

  /// [child] with [overlay] over the dial, whose square is [size] wide and
  /// starts [top] from the top of [child], centred across. In a [Stack]
  /// around the whole of [child], so that the overlay can take touches past
  /// the dial's square.
  static Widget _withOverlay(
    Widget? overlay, {
    required double top,
    required double size,
    required Widget child,
  }) {
    if (overlay == null) return child;
    return Stack(
      // The child keeps the constraints it had without the overlay.
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: top - overlayBleed,
          left: 0,
          right: 0,
          height: size + 2 * overlayBleed,
          child: Center(
            child: SizedBox(
              width: size,
              height: size + 2 * overlayBleed,
              child: RepaintBoundary(child: overlay),
            ),
          ),
        ),
      ],
    );
  }

  /// [child] with [sheet] over it from [top] to [bottom], across its whole
  /// width but [inset] on each side, see [headerSheet].
  static Widget _withSheet(
    Widget? sheet, {
    required double top,
    required double bottom,
    required double inset,
    required Widget child,
  }) {
    if (sheet == null || bottom <= top) return child;
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: top,
          left: inset,
          right: inset,
          height: bottom - top,
          child: sheet,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLandscape(context)) return _landscape();
    return LayoutBuilder(
      builder: (context, constraints) {
        final m = _portrait(
          constraints.biggest,
          rowExtent: _rowExtent(context),
        );
        final float = SectionFloat.of(context);
        final overlay = dialOverlay;
        final bleed = math.min(headerBleed, _margin);
        Widget scroll = SingleChildScrollView(
          child: ConstrainedBox(
            // The dial and the rows sit in the same place on every tab, and
            // the screen scrolls when they do not fit (very large text).
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: _withSheet(
              headerSheet,
              // From just under the hub to the bottom of the first row.
              top:
                  m.top +
                  m.size / 2 * (1 + DialGeometry.hubFraction) +
                  sheetHubGap,
              bottom: m.top + m.size + m.gap + _rowExtent(context),
              inset: _margin - bleed,
              child: _withOverlay(
                overlay,
                top: m.top,
                size: m.size,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    SizedBox(height: m.top),
                    SizedBox.square(
                      key: dialKey,
                      dimension: m.size,
                      // A layer of its own: a hub that changes (a beat, the
                      // clock, a chord) does not repaint the rows under it. Its
                      // own accessible node, so that the hub stays its own size.
                      child: Semantics(
                        container: true,
                        child: RepaintBoundary(child: dial),
                      ),
                    ),
                    SizedBox(height: m.gap),
                    for (final (i, row) in [header, upper, lower].indexed) ...[
                      if (i > 0) const SizedBox(height: _rowGap),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: _margin - (i == 0 ? bleed : 0),
                        ),
                        child: _row(
                          context,
                          i,
                          row,
                          Axis.horizontal,
                          bleed: i == 0 ? bleed : 0,
                        ),
                      ),
                    ],
                    const SizedBox(height: _bottomGap),
                  ],
                ),
              ),
            ),
          ),
        );
        if (float != null) {
          // The disc under the pages follows this page when it scrolls.
          scroll = NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
                float.scrolls[float.index] = n.metrics.pixels;
              }
              return false;
            },
            child: scroll,
          );
        }
        return scroll;
      },
    );
  }

  /// Reserve the bottom three rows first; centre the largest fitting dial
  /// in all the space above them. The shell reserves the fourth row (tabs)
  /// and system safe area separately. On a short screen keep the dial usable
  /// and let the page scroll; oversized row content can also grow naturally.
  static ({double size, double top, double gap}) _portrait(
    Size area, {
    double rowExtent = rowHeight,
  }) {
    final room = math.max(
      232.0,
      area.height - 3 * rowExtent - 2 * _rowGap - _bottomGap,
    );
    final size = math.max(
      200.0,
      math.min(math.min(area.width - 32, _maxSize), room - 32),
    );
    final margin = math.max(0.0, (room - size) / 2);
    return (size: size, top: margin, gap: margin);
  }

  /// The size of the dial in landscape, in an area of [area]: nearly the
  /// whole height, but never so wide that the column of rows loses its
  /// minimum width; very narrow phones get a smaller dial.
  static double _landscapeSize(Size area) => math
      .min(
        math.min(_maxSize, area.height - 56),
        area.width - columnMinWidth - 48,
      )
      .clamp(_minLandscapeDial, _maxSize)
      .toDouble();

  /// Where the dial sits in the area of the pages: the one place of the
  /// disc under them, the same as the dial of the section on screen.
  static Rect dialRect(
    Size area, {
    required bool landscape,
    double rowExtent = rowHeight,
  }) {
    if (landscape) {
      final size = _landscapeSize(area);
      return Rect.fromLTWH(16, (area.height - size) / 2, size, size);
    }
    final m = _portrait(area, rowExtent: rowExtent);
    return Rect.fromLTWH((area.width - m.size) / 2, m.top, m.size, m.size);
  }

  Widget _landscape() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final size = _landscapeSize(constraints.biggest);
        // As in portrait, the rows start where the block would if it were
        // centred with every row at its minimum height, so they never move
        // between tabs; the settings button has the room above.
        final room = height - _cornerRoom - 16;
        final rowsHeight = 3 * _rowExtent(context) + 2 * _rowGap;
        final top = math.max(0.0, (room - rowsHeight) / 2);
        return SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(width: 16),
              FlipDetector(
                child: SizedBox(
                  width: size,
                  child: _withOverlay(
                    dialOverlay,
                    top: (height - size) / 2,
                    size: size,
                    child: Center(
                      child: SizedBox.square(
                        key: dialKey,
                        dimension: size,
                        // A layer of its own: a hub that changes (a beat, the
                        // clock, a chord) does not repaint the rows under it.
                        child: Semantics(
                          container: true,
                          child: RepaintBoundary(child: dial),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, _cornerRoom, 16, 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: math.max(0, room)),
                    child: Column(
                      children: [
                        SizedBox(height: top),
                        for (final (i, row) in [
                          header,
                          upper,
                          lower,
                        ].indexed) ...[
                          if (i > 0) const SizedBox(height: _rowGap),
                          _row(context, i, row, Axis.vertical),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The disc and the hub of the dial, drawn once under the pages: moving
/// between tabs the circle and the background stay still and only the ring
/// and the controls of each section come and go over them.
class DialBackdrop extends StatelessWidget {
  const DialBackdrop({
    super.key,
    required this.pages,
    required this.scrolls,
    required this.landscape,
    required this.disc,
    required this.hub,
  });

  final PageController pages;
  final SectionScrolls scrolls;
  final bool landscape;
  final Color disc;
  final Color hub;

  /// Marks the disc, for tests.
  static const discKey = ValueKey('dialDisc');

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final rect = DialLayout.dialRect(
          constraints.biggest,
          landscape: landscape,
          rowExtent: DialLayout._rowExtent(context),
        );
        return AnimatedBuilder(
          animation: Listenable.merge([pages, scrolls]),
          builder: (context, _) {
            // In portrait the dial scrolls with its page (very large text).
            final scroll = landscape
                ? 0.0
                : scrolls.at(SectionFloat.pageOf(pages));
            return Stack(
              children: [
                Positioned.fromRect(
                  key: discKey,
                  rect: rect.shift(Offset(0, -scroll)),
                  child: ExcludeSemantics(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _BasePainter(disc: disc, hub: hub),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _BasePainter extends CustomPainter {
  const _BasePainter({required this.disc, required this.hub});

  final Color disc;
  final Color hub;

  @override
  void paint(Canvas canvas, Size size) =>
      DialGeometry(size).paintBase(canvas, disc: disc, hub: hub);

  @override
  bool shouldRepaint(_BasePainter old) => old.disc != disc || old.hub != hub;
}
