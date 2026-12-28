import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/settings.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../audio/pitch.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/dial.dart';
import '../../widgets/navigation_edge.dart';
import '../../widgets/row_controls.dart';
import 'harmony.dart';
import 'harmony_controller.dart';
import 'harmony_names.dart';

/// The chords of the progression under the Harmony circle, four bars at a
/// time as a lead sheet writes them (RF-ARM-20): in each bar the chord in
/// the key touched, and under it, always in the same place, its Roman
/// numeral. The bar playing is ivory, as its note on the circle; the bar
/// the progression starts from, and starts from again once stopped, always
/// has an ivory edge. Touching a bar only chooses it, as the Player's A-B
/// handles: while nothing plays the edge moves there, and while it plays the
/// music (and the edge) goes there on the next bar line. Only the centre of
/// the circle starts and stops it. A progression longer than
/// four bars is shown a line at a time, with the number of its first bar in
/// the corner (none on the first line: it plainly starts the progression),
/// and the arrows show the other lines; an arrow with no line
/// to show is hidden, its place kept so that the bars never move. While the
/// last bar of a line plays, the right arrow gives way to the chord the next
/// line starts with ("then B♭7"), which shows that line too. In the place of the
/// Player's passage strip; off, like the strip with no track, outside a
/// progression.
class ChordRow extends StatefulWidget {
  const ChordRow({
    super.key,
    required this.harmony,
    required this.names,
    required this.settings,
  });

  final HarmonyController harmony;
  final NoteNames names;

  /// Whether every bar is open over the circle ([ChordSheet]).
  final AppSettings settings;

  /// Whether [giro] is longer than a line, so that all its bars can open
  /// over the circle (RF-ARM-25): in portrait, where there is room for them
  /// between the hub and the row.
  static bool opens(BuildContext context, Giro giro) =>
      !DialLayout.isLandscape(context) && giro.length > barsPerLine(giro);

  /// Chords in a line: four bars of one chord, as a lead sheet writes
  /// them; in a giro with bars of two chords (RF-ARM-21), two bars, so that
  /// every chord keeps the room of a whole cell (see [barsPerLine]).
  static const perLine = 4;

  /// Bars in a line of [giro]: [perLine], or half as many when any of its
  /// bars holds two chords; the bars of one chord then take the room of two
  /// too, so that the lines keep the bar lines of the giro.
  static int barsPerLine(Giro giro) =>
      giro.secondHalves.isEmpty ? perLine : perLine ~/ 2;

  /// Marks the row, for tests.
  static const rowKey = Key('chordRow');

  /// The key of the cell of [bar] (0 for the first), for tests.
  static Key barKey(int bar) => Key('chordRowBar$bar');

  /// The box of each bar is drawn this much in from the top and bottom of
  /// the row: as tall as the buttons and fields of the rows under it, as
  /// the Player's strip.
  static const inset =
      (LowEndShape.controlRowHeight - 2 * 16 - rowLineHeight) / 2;

  /// The place of each arrow, kept when the arrow is hidden: as wide as an
  /// icon button.
  static const sideWidth = 48.0;

  /// Marks the chord the next line starts with, for tests.
  static const nextKey = Key('chordRowNext');

  /// The repeat sign of a lead sheet: the same chord as the bar before.
  static const simile = '\u{1D10E}';

  @override
  State<ChordRow> createState() => _ChordRowState();
}

class _ChordRowState extends State<ChordRow> {
  /// The line the arrows moved to, or null to show the line playing (or,
  /// while nothing plays, the line the progression starts from).
  int? _browsed;

  /// The line playing when the arrows were last touched: once the music
  /// reaches another line, the row follows it again.
  int? _playingWhenBrowsed;

  HarmonyController get harmony => widget.harmony;

  /// The bar heard now: while it waits to go to another bar, still the one
  /// playing.
  int get _heard => harmony.leavingBar ?? harmony.step;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final steps = harmony.music.giro.bars;
    final perLine = ChordRow.barsPerLine(harmony.music.giro);
    final active = harmony.music.voicing == HarmonyVoicing.progression;
    final playing = active && harmony.isPlaying ? _heard : null;
    final lines = (steps.length + perLine - 1) ~/ perLine;
    final home = (playing ?? harmony.music.startBar) ~/ perLine;
    final sheetOpen =
        active &&
        widget.settings.allBars &&
        ChordRow.opens(context, harmony.music.giro);
    if (_browsed != null &&
        (!active ||
            sheetOpen ||
            (playing != null && home != _playingWhenBrowsed))) {
      // Closing the open bars shows the line playing, or the one it starts
      // from, never one looked at before.
      _browsed = null;
    }
    final line = (_browsed ?? home).clamp(0, lines - 1);
    final from = line * perLine;
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Durations.short4;
    final bars = _Bars(context, harmony, widget.names, motion);

    void browse(int to) => setState(() {
      _browsed = to;
      _playingWhenBrowsed = playing == null ? null : home;
    });

    // While the last bar of a line of a longer progression plays, the chord
    // the next line starts with (the first bar, after the last line), in
    // the place of the right arrow: so a musician reading the line sees
    // where it goes.
    final next = (from + perLine) % steps.length;
    final showNext =
        playing != null &&
        lines > 1 &&
        _browsed == null &&
        !harmony.goingToBar &&
        playing == from + perLine - 1;

    Widget cell(int bar) => bars.cell(bar, lineStart: from, playing: playing);

    // Every bar open over the circle: they are all there, this one too, so
    // the row keeps only its place.
    if (sheetOpen) {
      return const SizedBox(
        key: ChordRow.rowKey,
        height: LowEndShape.controlRowHeight,
      );
    }

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: ChordRow.inset),
      child: Row(
        children: [
          // An arrow with no line to show is hidden, its place kept, so
          // that the bars stand in the same place in every progression.
          SizedBox.square(
            dimension: ChordRow.sideWidth,
            child: line > 0
                ? IconButton(
                    tooltip: l10n.chordRowEarlier,
                    onPressed: () => browse(line - 1),
                    icon: const Icon(Icons.chevron_left),
                  )
                : null,
          ),
          for (var i = 0; i < perLine; i++) ...[
            if (i > 0) const SizedBox(width: rowGap),
            Expanded(child: cell(from + i)),
          ],
          SizedBox.square(
            dimension: ChordRow.sideWidth,
            child: AnimatedSwitcher(
              duration: motion,
              child: showNext
                  ? _NextChord(
                      key: ChordRow.nextKey,
                      then: l10n.chordRowThen,
                      name: bars.name(next),
                      tooltip: l10n.chordRowLater,
                      onTap: () => browse((line + 1) % lines),
                    )
                  : line < lines - 1
                  ? IconButton(
                      tooltip: l10n.chordRowLater,
                      onPressed: () => browse(line + 1),
                      icon: const Icon(Icons.chevron_right),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
    // Off outside a progression, as the Player's strip with no track: in its
    // place, showing the progression chosen, but out of reach.
    return SizedBox(
      key: ChordRow.rowKey,
      height: LowEndShape.controlRowHeight,
      child: IgnorePointer(
        ignoring: !active,
        child: ExcludeSemantics(
          excluding: !active,
          child: AnimatedOpacity(
            opacity: active ? 1 : 0.38,
            duration: motion,
            curve: Easing.standard,
            child: row,
          ),
        ),
      ),
    );
  }
}

/// How each bar is written, the same in the row and in the open bars: the
/// chord (or the two of a bar of two), its numeral, its edge and its fill.
class _Bars {
  _Bars(this.context, this.harmony, this.names, this.motion);

  final BuildContext context;
  final HarmonyController harmony;
  final NoteNames names;
  final Duration motion;

  /// The chord of [bar] as a sign, and its words for screen readers.
  ({String sign, String words}) name(int bar) =>
      writtenChord(harmony.barChord(bar), harmony.music.barLetter(bar), names);

  /// The chord a bar changes to halfway through (RF-ARM-21), or null.
  ({String sign, String words, String numeral})? second(int bar) {
    final chord = harmony.secondHalfChord(bar);
    final step = harmony.music.giro.secondHalf(bar);
    if (chord == null || step == null) return null;
    final (:sign, :words) = writtenChord(
      chord,
      harmony.music.secondHalfLetter(bar),
      names,
    );
    return (sign: sign, words: words, numeral: step.numeral);
  }

  /// The cell of [bar], in a line that starts with [lineStart]; [playing]
  /// is the bar heard, or null.
  Widget cell(int bar, {required int lineStart, required int? playing}) {
    final l10n = AppLocalizations.of(context);
    final steps = harmony.music.giro.bars;
    if (bar >= steps.length) return const SizedBox.shrink();
    final active = harmony.music.voicing == HarmonyVoicing.progression;
    final lit = bar == playing;
    final written = name(bar);
    final two = second(bar);
    return _BarCell(
      key: ChordRow.barKey(bar),
      sign: written.sign,
      numeral: steps[bar].numeral,
      second: two == null ? null : (sign: two.sign, numeral: two.numeral),
      label:
          '${l10n.barOfBars(bar + 1, steps.length)}, ${written.words}'
          '${two == null ? '' : ' ${l10n.chordRowThen} ${two.words}'}',
      lit: lit,
      // In a bar of two chords, only the half heard is lit.
      litHalf: lit && two != null ? harmony.heardHalf : null,
      // The bar it starts from, stopped or playing, so that stopping holds
      // no surprise; a bar touched while it plays becomes it at once (the
      // music goes there on the bar line). A new style carries on to the
      // bar that follows without moving it.
      start: active && bar == harmony.music.startBar,
      // The same chord as the bar before, inside the line: the repeat
      // sign, as on a lead sheet; the bar playing still shows its name.
      // A bar of two chords is always written out, as is the bar after
      // one.
      repeat:
          bar > lineStart &&
          !lit &&
          two == null &&
          !harmony.music.splits(bar - 1) &&
          name(bar - 1).sign == written.sign,
      // The number of the line's first bar, as at the start of each line
      // of a score; none for the first line, which plainly starts at bar
      // 1 (a progression of four bars then shows none).
      number: bar == lineStart && bar > 0 ? bar + 1 : null,
      motion: motion,
      // A touch on a bar (RF-ARM-20), the same on every bar: it chooses
      // the bar the progression starts from. While nothing plays, nothing
      // sounds: the centre of the circle starts it from there. While it
      // plays, the music goes there on the next bar line (the bar playing
      // starts again from its top). A bar never starts or stops the music:
      // the centre of the circle does, or a note.
      onTap: active
          ? () {
              HapticFeedback.selectionClick();
              harmony.goToBar(bar);
            }
          : null,
    );
  }
}

/// Every bar of a progression longer than the chord row at once
/// (RF-ARM-25, Luigi's idea of 28 December 2026): the arrow over the row
/// opens them upwards, line under line as the row writes them, over the
/// bottom of the circle and never over its hub, which still starts and
/// stops; the lowest line in the place of the row, the arrow beside the
/// highest closes them again. Open or closed is kept for every song. While the
/// player reads them the bar playing is lit as in the row, and a touch on a
/// bar does what it does there. Where there is not room for every line
/// (a small phone, two chords in a bar), the lines scroll and follow the
/// music. In portrait only; in landscape the row keeps its arrows.
class ChordSheet extends StatelessWidget {
  const ChordSheet({
    super.key,
    required this.harmony,
    required this.names,
    required this.settings,
  });

  final HarmonyController harmony;
  final NoteNames names;
  final AppSettings settings;

  /// The arrow that opens every bar, for tests.
  static const openKey = Key('chordSheetOpen');

  /// The open bars, for tests.
  static const sheetKey = Key('chordSheet');

  /// The arrow that closes them, for tests.
  static const closeKey = Key('chordSheetClose');

  /// Room over the row for the arrow that opens them: as tall as an icon
  /// button.
  static const arrowHeight = 48.0;

  /// Over each line of bars: room for the number of its first bar, over its
  /// edge.
  static const lineGap = 12.0;

  @override
  Widget build(BuildContext context) {
    final giro = harmony.music.giro;
    final active = harmony.music.voicing == HarmonyVoicing.progression;
    if (!active || !ChordRow.opens(context, giro)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final open = settings.allBars;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final motion = reduce ? Duration.zero : Durations.short4;
    final grow = reduce ? Duration.zero : Durations.medium2;
    final extent = DialLayout.rowExtentOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final Widget child;
        if (open) {
          child = _OpenBars(
            harmony: harmony,
            names: names,
            maxHeight: box.maxHeight,
            motion: motion,
            onClose: () => settings.setAllBars(false),
          );
        } else if (box.maxHeight >= extent + arrowHeight) {
          // Just over the row, in the middle: borderless, as its arrows.
          child = Padding(
            padding: EdgeInsets.only(bottom: extent),
            child: SizedBox(
              height: arrowHeight,
              child: Semantics(
                expanded: false,
                child: IconButton(
                  key: openKey,
                  tooltip: l10n.chordRowAll,
                  onPressed: () => settings.setAllBars(true),
                  icon: const Icon(Icons.expand_less),
                ),
              ),
            ),
          );
        } else {
          // No room over the row: its arrows are enough.
          child = const SizedBox.shrink();
        }
        return Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedSwitcher(
            duration: grow,
            switchInCurve: Easing.emphasizedDecelerate,
            switchOutCurve: Easing.emphasizedAccelerate,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.bottomCenter,
              children: [...previous, ?current],
            ),
            // The bars grow upwards from the row, and go back into it.
            transitionBuilder: (child, animation) => SizeTransition(
              sizeFactor: animation,
              alignment: Alignment.bottomCenter,
              child: child,
            ),
            child: KeyedSubtree(key: ValueKey(open), child: child),
          ),
        );
      },
    );
  }
}

/// The open bars of a [ChordSheet]. Opened again while they still close, the
/// old ones and the new are on screen together: each has its own scroll.
class _OpenBars extends StatefulWidget {
  const _OpenBars({
    required this.harmony,
    required this.names,
    required this.maxHeight,
    required this.motion,
    required this.onClose,
  });

  final HarmonyController harmony;
  final NoteNames names;
  final double maxHeight;
  final Duration motion;
  final VoidCallback onClose;

  @override
  State<_OpenBars> createState() => _OpenBarsState();
}

class _OpenBarsState extends State<_OpenBars> {
  final _scroll = ScrollController();

  /// The line last brought into sight, so that the lines follow the music
  /// only when it moves to another.
  int? _followed;

  /// Height of a cell: as in the row.
  static const _cellHeight = LowEndShape.controlRowHeight - 2 * ChordRow.inset;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Brings [line] into sight when the lines scroll.
  void _follow(int line) {
    if (line == _followed) return;
    final motion = widget.motion;
    _followed = line;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final position = _scroll.position;
      const pitch = _cellHeight + ChordSheet.lineGap;
      // With the room for its number.
      final top = line * pitch;
      final bottom = top + pitch;
      double? to;
      if (top < position.pixels) to = top;
      if (bottom > position.pixels + position.viewportDimension) {
        to = bottom - position.viewportDimension;
      }
      if (to == null) return;
      to = to.clamp(0, position.maxScrollExtent);
      if (motion == Duration.zero) {
        _scroll.jumpTo(to);
      } else {
        _scroll.animateTo(to, duration: motion, curve: Easing.standard);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final harmony = widget.harmony;
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final giro = harmony.music.giro;
    final perLine = ChordRow.barsPerLine(giro);
    final lines = (giro.length + perLine - 1) ~/ perLine;
    final playing = harmony.isPlaying
        ? (harmony.leavingBar ?? harmony.step)
        : null;
    final bars = _Bars(context, harmony, widget.names, widget.motion);
    _follow((playing ?? harmony.music.startBar) ~/ perLine);
    return Material(
      key: ChordSheet.sheetKey,
      // A sheet over the circle: it takes the touches meant for the notes
      // under it.
      color: scheme.surfaceContainerLow,
      elevation: 3,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(LowEndShape.radius),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _SheetEdgePainter(
          LowEndColors.of(context).bottomNavigationBorder,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: widget.maxHeight),
          child: Stack(
            children: [
              Padding(
                // The bars scroll under the line, never over it.
                padding: const EdgeInsets.only(top: LowEndShape.navigationLine),
                child: SingleChildScrollView(
                  controller: _scroll,
                  // The lowest line where the row's bars are.
                  padding: const EdgeInsets.only(bottom: ChordRow.inset),
                  child: Column(
                    children: [
                      for (var line = 0; line < lines; line++) ...[
                        const SizedBox(height: ChordSheet.lineGap),
                        SizedBox(
                          height: _cellHeight,
                          child: Row(
                            children: [
                              // The places of the row's arrows: the bars
                              // stand where they stand in the row.
                              const SizedBox(width: ChordRow.sideWidth),
                              for (var i = 0; i < perLine; i++) ...[
                                if (i > 0) const SizedBox(width: rowGap),
                                Expanded(
                                  child: bars.cell(
                                    line * perLine + i,
                                    lineStart: line * perLine,
                                    playing: playing,
                                  ),
                                ),
                              ],
                              const SizedBox(width: ChordRow.sideWidth),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              // In the place of the row's right arrow, beside the first line
              // and still there when the lines scroll.
              Positioned(
                top: LowEndShape.navigationLine + ChordSheet.lineGap,
                right: 0,
                width: ChordRow.sideWidth,
                height: _cellHeight,
                child: Semantics(
                  expanded: true,
                  child: IconButton(
                    key: ChordSheet.closeKey,
                    tooltip: l10n.chordRowOne,
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.expand_more),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The edge of the open bars, so that they stand out from the circle under
/// them (chosen by Luigi, 28 December 2026): the [accent] line of the tabs
/// round the top corners, fading away down the sides and into the ground.
class _SheetEdgePainter extends CustomPainter {
  const _SheetEdgePainter(this.accent);

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = LowEndShape.radius;
    const line = LowEndShape.navigationLine;
    // How far down the sides the line goes before it is gone.
    const fade = 1.5 * radius;
    final clear = accent.withValues(alpha: 0);
    final top = Rect.fromLTWH(0, 0, size.width, fade);
    canvas.drawRect(
      top,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: NavigationEdge.glowStrength),
            clear,
          ],
        ).createShader(top),
    );
    const corner = Radius.circular(radius - line / 2);
    canvas.drawPath(
      Path()
        ..moveTo(line / 2, fade)
        ..lineTo(line / 2, radius)
        ..arcToPoint(const Offset(radius, line / 2), radius: corner)
        ..lineTo(size.width - radius, line / 2)
        ..arcToPoint(Offset(size.width - line / 2, radius), radius: corner)
        ..lineTo(size.width - line / 2, fade),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = line
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accent, accent, clear],
          stops: const [0, 0.3, 1],
        ).createShader(top),
    );
  }

  @override
  bool shouldRepaint(_SheetEdgePainter old) => old.accent != accent;
}

/// One bar of the row: the chord above, its Roman numeral under it, each
/// always in its own place; ivory while it plays, an ivory edge on the bar
/// the progression starts from. A bar of two chords is split in two halves,
/// each with its chord, as a lead sheet writes it: only the half heard is
/// ivory, the edge goes round the whole bar.
class _BarCell extends StatelessWidget {
  const _BarCell({
    super.key,
    required this.sign,
    required this.numeral,
    this.second,
    required this.label,
    required this.lit,
    this.litHalf,
    required this.start,
    required this.repeat,
    required this.number,
    required this.motion,
    required this.onTap,
  });

  final String sign;
  final String numeral;

  /// The chord of the second half of a bar of two, or null.
  final ({String sign, String numeral})? second;

  /// The bar and its chord, for screen readers.
  final String label;

  /// The bar playing.
  final bool lit;

  /// In a bar of two chords playing, the half heard: 0 or 1.
  final int? litHalf;

  /// The bar the progression starts from.
  final bool start;

  /// The same chord as the bar before: the repeat sign in its place.
  final bool repeat;

  /// The bar's number in the corner, or null for none.
  final int? number;
  final Duration motion;

  /// Null outside a progression.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = LowEndColors.of(context);
    final scheme = theme.colorScheme;
    final ink = lit ? colors.onActiveFill : scheme.onSurface;
    final soft = lit ? colors.onActiveFill : scheme.onSurfaceVariant;
    final edge = start ? 2 * DialGeometry.edgeWidth : DialGeometry.edgeWidth;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LowEndShape.fieldRadius),
      side: BorderSide(
        color: start ? colors.activeFill : scheme.outline,
        width: edge,
      ),
    );
    // What is inside the edge (the decoration pads the child by its width):
    // rounded as the inside of the edge, so that a half lit fills
    // the corners as a whole bar does, with no dark wedge.
    final inside = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LowEndShape.fieldRadius - edge),
    );
    final title = theme.textTheme.titleMedium;
    final number = this.number;
    // The fill under the badge: lit while the bar, or its first half,
    // plays.
    final under = lit && (second == null || litHalf == 0);
    return Semantics(
      button: onTap != null,
      selected: lit,
      value: start ? l10n.chordRowStart : null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: AnimatedContainer(
              duration: motion,
              curve: Easing.standard,
              decoration: ShapeDecoration(
                color: lit && second == null
                    ? colors.activeFill
                    : scheme.outlineVariant,
                shape: shape,
              ),
              child: Material(
                type: MaterialType.transparency,
                shape: inside,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Stack(
                    children: [
                      if (second case final second?)
                        Positioned.fill(
                          child: _Halves(
                            chords: [(sign: sign, numeral: numeral), second],
                            lit: litHalf,
                            motion: motion,
                          ),
                        )
                      else
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(6, 12, 6, 2),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    repeat ? ChordRow.simile : sign,
                                    style: title?.copyWith(
                                      color: repeat ? soft : ink,
                                      fontSize: repeat
                                          ? 1.4 * (title.fontSize ?? 16)
                                          : null,
                                      fontWeight: lit ? FontWeight.w700 : null,
                                      height: 1.2,
                                    ),
                                  ),
                                  Text(
                                    numeral,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: soft,
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // The bar number on the top corner, a Material badge in the fill
          // of the bar and the ink of its chord, ringed in the colour of the
          // edge: a piece of the bar, over the edge, never over the chords.
          if (number != null)
            Positioned(
              left: 6,
              top: -7,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: StadiumBorder(side: BorderSide(color: scheme.outline)),
                ),
                child: Badge(
                  label: Text('$number'),
                  backgroundColor: under
                      ? colors.activeFill
                      : scheme.outlineVariant,
                  textColor: under ? colors.onActiveFill : scheme.onSurface,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The two halves of a bar of two chords, side by side with a thin line
/// between them. Both names in one size, the size the longer of them fits
/// in, so that neither looks the more important; the half heard is ivory.
class _Halves extends StatelessWidget {
  const _Halves({
    required this.chords,
    required this.lit,
    required this.motion,
  });

  final List<({String sign, String numeral})> chords;

  /// The half heard, or null when the bar is not playing.
  final int? lit;
  final Duration motion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = LowEndColors.of(context);
    final scheme = theme.colorScheme;
    final title = theme.textTheme.titleMedium;
    final small = theme.textTheme.bodySmall;
    final scaler = MediaQuery.textScalerOf(context);
    const sides = 3.0;
    return LayoutBuilder(
      builder: (context, box) {
        final base = title?.fontSize ?? 16;
        // Measured bold, as the half heard is written, so that lighting up
        // never changes the size.
        double widthOf(String text) {
          final painter = TextPainter(
            text: TextSpan(
              text: text,
              style: title?.copyWith(fontWeight: FontWeight.w700),
            ),
            textDirection: TextDirection.ltr,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        }

        final room = (box.maxWidth - DialGeometry.edgeWidth) / 2 - 2 * sides;
        final widest = chords.map((c) => widthOf(c.sign)).reduce(math.max);
        // Never below a tenth of the size, nor at or below zero in a cell
        // squeezed to almost nothing (a narrow browser window).
        final scale = widest > room && widest > 0
            ? math.max(room / widest, 0.1)
            : 1.0;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (half, chord) in chords.indexed) ...[
              if (half > 0)
                SizedBox(
                  width: DialGeometry.edgeWidth,
                  child: ColoredBox(color: scheme.outline),
                ),
              Expanded(
                child: AnimatedContainer(
                  duration: motion,
                  curve: Easing.standard,
                  color: half == lit ? colors.activeFill : null,
                  padding: const EdgeInsets.fromLTRB(sides, 12, sides, 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          chord.sign,
                          maxLines: 1,
                          style: title?.copyWith(
                            fontSize: base * scale,
                            color: half == lit
                                ? colors.onActiveFill
                                : scheme.onSurface,
                            fontWeight: half == lit ? FontWeight.w700 : null,
                            height: 1.2,
                          ),
                        ),
                        Text(
                          chord.numeral,
                          maxLines: 1,
                          style: small?.copyWith(
                            fontSize: (small.fontSize ?? 12) * scale,
                            color: half == lit
                                ? colors.onActiveFill
                                : scheme.onSurfaceVariant,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The chord the next line starts with, small, in the place of the right
/// arrow while the last bar of a line plays: "then" over its name, in the
/// quiet colour of the numerals. Touching it shows the next line, as the
/// arrow does; the music goes on where it is.
class _NextChord extends StatelessWidget {
  const _NextChord({
    super.key,
    required this.then,
    required this.name,
    required this.tooltip,
    required this.onTap,
  });

  final String then;

  /// The chord, as a sign and in words.
  final ({String sign, String words}) name;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final soft = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      label: '$then ${name.words}',
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    then,
                    style: theme.textTheme.labelSmall?.copyWith(color: soft),
                  ),
                  Text(
                    name.sign,
                    style: theme.textTheme.titleSmall?.copyWith(color: soft),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
