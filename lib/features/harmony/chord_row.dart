import 'dart:math' as math;

import 'package:flutter/gestures.dart';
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
    required this.place,
  });

  final HarmonyController harmony;
  final NoteNames names;

  /// Whether every bar is open over the circle ([ChordSheet]).
  final AppSettings settings;

  /// Where the row says which line it shows, for the [ChordSheet].
  final ChordRowPlace place;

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

  /// How far the row reaches into the screen's side margin: the arrows keep
  /// a full touch, out by the edge, and the bars get the room (Luigi, 28/12).
  static const bleed = 16.0;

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
    widget.place.line = line;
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

/// The line the [ChordRow] shows, for the [ChordSheet]: it is the one that
/// rises from the row's place.
class ChordRowPlace {
  int line = 0;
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
/// (RF-ARM-25, Luigi's idea of 28 December 2026): a drawer pulled up from
/// the row over the bottom of the circle, never over its hub, which still
/// starts and stops. The line of the row rises with the finger and the
/// others follow it, in their order, so nothing vanishes and nothing jumps;
/// the arrow rides on the edge of the drawer, ^ at the bottom and v at the
/// top (Luigi's choice of 28 December). It is dragged from the arrow, from
/// the row or, open, from anywhere on it; touching the arrow moves it too.
/// Open or closed is kept for every song. While the player reads them the
/// bar playing is lit as in the row, and a touch on a bar does what it does
/// there. Where the lines do not fit they first come closer and become a
/// little lower, then (a very small phone, two chords in a bar) they scroll
/// and follow the music. In portrait only; in landscape the row keeps its
/// arrows.
class ChordSheet extends StatefulWidget {
  const ChordSheet({
    super.key,
    required this.harmony,
    required this.names,
    required this.settings,
    required this.place,
  });

  final HarmonyController harmony;
  final NoteNames names;
  final AppSettings settings;

  /// The line the row shows, see [ChordRowPlace].
  final ChordRowPlace place;

  /// The arrow that opens and closes every bar, for tests.
  static const arrowKey = Key('chordSheetArrow');

  /// The open bars, for tests.
  static const sheetKey = Key('chordSheet');

  /// Room for the arrow over the lines: as tall as an icon button.
  static const arrowHeight = 48.0;

  @override
  State<ChordSheet> createState() => _ChordSheetState();
}

class _ChordSheetState extends State<ChordSheet>
    with SingleTickerProviderStateMixin {
  /// How far the drawer is open: 0 closed, 1 open.
  late final AnimationController _open = AnimationController(
    vsync: this,
    value: widget.settings.allBars ? 1 : 0,
  )..addStatusListener(_arrived);

  var _dragging = false;

  /// The line that leaves the row's place, or goes back into it: it stays
  /// the same during one movement, whatever the music does.
  int _line = 0;

  /// The lines, where they scroll: one for each time the drawer opens, so
  /// that it can start from the line of the row.
  ScrollController? _scroll;

  /// The line last brought into sight, so that the lines follow the music
  /// only when it moves to another.
  int? _followed;

  HarmonyController get harmony => widget.harmony;

  /// The line playing or, while nothing plays, the one it starts from.
  int get _home =>
      (harmony.isPlaying
          ? (harmony.leavingBar ?? harmony.step)
          : harmony.music.startBar) ~/
      ChordRow.barsPerLine(harmony.music.giro);

  @override
  void initState() {
    super.initState();
    widget.settings.addListener(_settle);
  }

  @override
  void didUpdateWidget(ChordSheet old) {
    super.didUpdateWidget(old);
    if (old.settings == widget.settings) return;
    old.settings.removeListener(_settle);
    widget.settings.addListener(_settle);
  }

  @override
  void dispose() {
    widget.settings.removeListener(_settle);
    _open.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  /// Chooses the line that moves, as a movement starts.
  void _leave() {
    if (_open.value == 0) _line = widget.place.line;
    if (_open.value == 1) _line = _home;
  }

  void _arrived(AnimationStatus status) {
    // Open again, the lines may have to follow the music.
    if (status == AnimationStatus.completed && mounted) setState(() {});
  }

  /// Moves the drawer where the settings say, from where it is.
  void _settle() {
    if (_dragging || !mounted) return;
    final to = widget.settings.allBars ? 1.0 : 0.0;
    if (_open.value == to) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _leave();
      _open.value = to;
      return;
    }
    if (!_open.isAnimating) _leave();
    // Let go near its end, it has less to do.
    final left = (_open.value - to).abs();
    _open.animateTo(
      to,
      duration: Durations.medium4 * (0.5 + left / 2),
      curve: Easing.standard,
    );
  }

  void _dragStart() {
    if (!_open.isAnimating) _leave();
    _dragging = true;
    _open.stop();
  }

  void _dragEnd(double velocity) {
    _dragging = false;
    // Thrown, it goes that way; let go, to the nearer end.
    final open = velocity.abs() >= 300 ? velocity < 0 : _open.value >= 0.5;
    widget.settings.setAllBars(open);
    _settle();
  }

  /// Brings [line] into sight when the lines scroll.
  void _follow(int line, _Drawer drawer, Duration motion) {
    if (line == _followed) return;
    _followed = line;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scroll = _scroll;
      if (scroll == null || !scroll.hasClients) return;
      final to = drawer.offsetFor(line, scroll.offset);
      if (to == scroll.offset) return;
      if (motion == Duration.zero) {
        scroll.jumpTo(to);
      } else {
        scroll.animateTo(to, duration: motion, curve: Easing.standard);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final giro = harmony.music.giro;
    final active = harmony.music.voicing == HarmonyVoicing.progression;
    if (!active || !ChordRow.opens(context, giro)) {
      _followed = null;
      if (_dragging) {
        // Taken from under the finger: it goes where it was kept.
        _dragging = false;
        WidgetsBinding.instance.addPostFrameCallback((_) => _settle());
      }
      return const SizedBox.shrink();
    }
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Durations.short4;
    final perLine = ChordRow.barsPerLine(giro);
    final count = (giro.length + perLine - 1) ~/ perLine;
    final playing = harmony.isPlaying
        ? (harmony.leavingBar ?? harmony.step)
        : null;
    final bars = _Bars(context, harmony, widget.names, motion);
    final lines = [
      for (var from = 0; from < giro.length; from += perLine)
        // Each a layer of its own, moved without being painted again.
        RepaintBoundary(
          child: Row(
            children: [
              // The places of the row's arrows: the bars stand where they
              // stand in the row.
              const SizedBox(width: ChordRow.sideWidth),
              for (var i = 0; i < perLine; i++) ...[
                if (i > 0) const SizedBox(width: rowGap),
                Expanded(
                  child: bars.cell(from + i, lineStart: from, playing: playing),
                ),
              ],
              const SizedBox(width: ChordRow.sideWidth),
            ],
          ),
        ),
    ];
    final extent = DialLayout.rowExtentOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final drawer = _Drawer(
          height: box.maxHeight,
          rowExtent: extent,
          lines: count,
        );
        return AnimatedBuilder(
          animation: _open,
          builder: (context, _) => _drawer(context, drawer, lines, motion),
        );
      },
    );
  }

  Widget _drawer(
    BuildContext context,
    _Drawer drawer,
    List<Widget> lines,
    Duration motion,
  ) {
    final l10n = AppLocalizations.of(context);
    final open = _open.value;
    // No room over the row for the arrow: the row's own are enough.
    if (open == 0 && drawer.closedTop < 0) {
      _followed = null;
      return const SizedBox.shrink();
    }
    final line = _line.clamp(0, lines.length - 1);
    if (open == 0) {
      _followed = null;
      if (_scroll case final scroll?) {
        _scroll = null;
        // Its lines leave the screen in this frame.
        WidgetsBinding.instance.addPostFrameCallback((_) => scroll.dispose());
      }
    } else {
      if (_scroll == null) {
        final from = open == 1 ? _home : line;
        _scroll = ScrollController(
          initialScrollOffset: drawer.offsetFor(from, 0),
        );
        _followed = from;
      }
      if (open == 1) _follow(_home, drawer, motion);
    }
    final top = drawer.top(open);
    final arrow = Semantics(
      expanded: widget.settings.allBars,
      child: IconButton(
        key: ChordSheet.arrowKey,
        tooltip: widget.settings.allBars ? l10n.chordRowOne : l10n.chordRowAll,
        onPressed: () => widget.settings.setAllBars(!widget.settings.allBars),
        icon: _Arrow(open: open),
      ),
    );
    return Stack(
      children: [
        if (open > 0)
          // The row gives its place to the line that leaves it.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: drawer.rowExtent,
            child: ColoredBox(color: Theme.of(context).scaffoldBackgroundColor),
          ),
        // Named, as the arrow in it: the drag under way stays with them when
        // the rest comes in.
        Positioned(
          key: const ValueKey('drawer'),
          top: top,
          left: 0,
          right: 0,
          bottom: 0,
          child: GestureDetector(
            // Closed, the notes and the bars under it have their touches;
            // open, it is a sheet over the circle.
            behavior: open > 0
                ? HitTestBehavior.opaque
                : HitTestBehavior.translucent,
            excludeFromSemantics: true,
            dragStartBehavior: DragStartBehavior.down,
            onVerticalDragStart: (_) => _dragStart(),
            onVerticalDragUpdate: (drag) =>
                _open.value -= drag.primaryDelta! / drawer.travel,
            onVerticalDragEnd: (drag) => _dragEnd(drag.primaryVelocity ?? 0),
            child: Stack(
              children: [
                if (open > 0)
                  Positioned.fill(
                    key: ChordSheet.sheetKey,
                    child: Stack(
                      children: [
                        Positioned.fill(child: _ground(context, open)),
                        Positioned.fill(
                          top: drawer.arrow - _Drawer.overhang,
                          child: _lines(drawer, lines, line, open),
                        ),
                      ],
                    ),
                  ),
                Positioned(
                  key: const ValueKey('arrow'),
                  top: 0,
                  left: 0,
                  right: 0,
                  height: ChordSheet.arrowHeight,
                  child: Center(child: arrow),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// What is under the lines; it comes in as the drawer leaves the row.
  Widget _ground(BuildContext context, double open) {
    final shown = (open / 0.15).clamp(0.0, 1.0);
    final theme = Theme.of(context);
    const shape = BorderRadius.vertical(
      top: Radius.circular(LowEndShape.radius),
    );
    // Lighter at the top, where it lies over the circle, and down to the
    // ebony of the page at the bottom, so that it has no lower edge (Luigi,
    // 28/12); its shadow falls only upwards, on the circle.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.colorScheme.surfaceContainerLow.withValues(alpha: shown),
            theme.scaffoldBackgroundColor.withValues(alpha: shown),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.3 * shown),
            blurRadius: 6,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _SheetEdgePainter(
          LowEndColors.of(context).bottomNavigationBorder,
          strength: shown,
        ),
      ),
    );
  }

  Widget _lines(_Drawer drawer, List<Widget> lines, int line, double open) {
    final scroll = _scroll!;
    final offset = scroll.hasClients
        ? scroll.offset
        : scroll.initialScrollOffset;
    // The row's own arrows go as its line leaves it.
    final side = 1 - (open / 0.3).clamp(0.0, 1.0);
    Widget arrow(IconData icon) => SizedBox(
      width: ChordRow.sideWidth,
      child: Opacity(opacity: side, child: Icon(icon)),
    );
    return SingleChildScrollView(
      controller: scroll,
      physics: open < 1 ? const NeverScrollableScrollPhysics() : null,
      child: SizedBox(
        height: drawer.content,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, bars) in lines.indexed)
              Positioned(
                key: ValueKey(i),
                top: drawer.lineTop(i, from: line, open: open, offset: offset),
                left: 0,
                right: 0,
                height: drawer.cellAt(open),
                child: i == line && side > 0
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          bars,
                          Row(
                            children: [
                              if (i > 0) arrow(Icons.chevron_left),
                              const Spacer(),
                              if (i < lines.length - 1)
                                arrow(Icons.chevron_right),
                            ],
                          ),
                        ],
                      )
                    : bars,
              ),
          ],
        ),
      ),
    );
  }
}

/// Where the parts of a [ChordSheet] are, closed, open and between the two,
/// in a space [height] tall with the row at its bottom.
class _Drawer {
  factory _Drawer({
    required double height,
    required double rowExtent,
    required int lines,
  }) {
    // The row is in the middle of its place, taller with a larger text.
    final floor =
        (rowExtent - LowEndShape.controlRowHeight) / 2 + ChordRow.inset;
    double needed(double arrow, double gap, double cell) =>
        arrow + lines * cell + (lines - 1) * gap + floor;
    if (needed(ChordSheet.arrowHeight, _gap, _cell) <= height) {
      return _Drawer._(
        height: height,
        rowExtent: rowExtent,
        lines: lines,
        floor: floor,
        arrow: ChordSheet.arrowHeight,
        gap: _gap,
        cell: _cell,
      );
    }
    // A small phone: a tighter arrow, closer lines, lower bars.
    const arrow = ChordSheet.arrowHeight - 4;
    return _Drawer._(
      height: height,
      rowExtent: rowExtent,
      lines: lines,
      floor: floor,
      arrow: arrow,
      gap: overhang,
      cell: ((height - needed(arrow, overhang, 0)) / lines).clamp(
        _lowestCell,
        _cell,
      ),
    );
  }

  _Drawer._({
    required this.height,
    required this.rowExtent,
    required this.lines,
    required this.floor,
    required this.arrow,
    required this.gap,
    required this.cell,
  });

  /// Height of a bar and room over it, as the row has them.
  static const _cell = LowEndShape.controlRowHeight - 2 * ChordRow.inset;
  static const _gap = 12.0;

  /// As low as a bar becomes on a small phone: still a full touch.
  static const _lowestCell = 48.0;

  /// How much the number of a line's first bar rises over its edge.
  static const overhang = 8.0;

  final double height;
  final double rowExtent;
  final int lines;

  /// Room under the lowest line.
  final double floor;

  /// Room over the highest line, for the arrow.
  final double arrow;

  /// Between two open lines, and how tall they are.
  final double gap;
  final double cell;

  /// Where the bars of the row are.
  double get _rowTop => height - floor - _cell;

  /// The edge of the drawer when it is closed, the arrow just over the row,
  /// and when it is open.
  double get closedTop => _rowTop - ChordSheet.arrowHeight;
  double get _openTop => math.max(0, height - content - (arrow - overhang));

  /// How far the edge goes from closed to open.
  double get travel => math.max(1, closedTop - _openTop);

  double top(double open) =>
      math.max(0, closedTop + (_openTop - closedTop) * open);

  double cellAt(double open) => _cell + (cell - _cell) * open;

  /// The height of all the lines open, with the room over the first for its
  /// overhang and that under the last.
  double get content => overhang + lines * cell + (lines - 1) * gap + floor;

  double _openLine(int line) => overhang + line * (cell + gap);

  /// The top of [line] among the lines, scrolled by [offset], while the
  /// drawer is [open] this much: closed, the line [from] is in the place of
  /// the row and the others over and under it, out of sight.
  double lineTop(
    int line, {
    required int from,
    required double open,
    required double offset,
  }) {
    if (open == 1) return _openLine(line);
    final over = arrow - overhang;
    final closed = _rowTop + (line - from) * (_cell + _gap);
    final opened = _openTop + over + _openLine(line) - offset;
    // Seen from the top of the lines, which moves with the edge.
    return closed + (opened - closed) * open - (top(open) + over) + offset;
  }

  /// How far the open lines scroll from [offset] to have [line] in sight,
  /// with the line after it: what comes next is always seen. While both are
  /// in sight nothing moves; when they are not, [line] goes to the top, so
  /// that the lines move once for all those that fit, not at every line.
  double offsetFor(int line, double offset) {
    final room = height - _openTop - (arrow - overhang);
    final top = _openLine(line) - overhang;
    final next = math.min(line + 1, lines - 1);
    final bottom = _openLine(next) + cell + ChordRow.inset;
    final inSight = top >= offset && bottom <= offset + room;
    final to = inSight ? offset : top;
    return to.clamp(0, math.max(0, content - room));
  }
}

/// The arrow of the drawer: ^ closed, flat halfway, v open, so that it
/// always points where the drawer goes.
class _Arrow extends StatelessWidget {
  const _Arrow({required this.open});

  final double open;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return CustomPaint(
      size: Size.square(theme.size ?? 24),
      painter: _ArrowPainter(
        open,
        theme.color ?? Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter(this.open, this.color);

  final double open;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // The size and the stroke of the icons it stands for (expand_less and
    // expand_more).
    final unit = size.width / 24;
    final middle = size.center(Offset.zero);
    final rise = 3 * unit * (1 - 2 * open);
    canvas.drawPath(
      Path()
        ..moveTo(middle.dx - 6 * unit, middle.dy + rise)
        ..lineTo(middle.dx, middle.dy - rise)
        ..lineTo(middle.dx + 6 * unit, middle.dy + rise),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * unit,
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter old) =>
      old.open != open || old.color != color;
}

/// The edge of the open bars, so that they stand out from the circle under
/// them (chosen by Luigi, 28 December 2026): the [accent] line of the tabs
/// round the top corners, fading away down the sides and into the ground.
class _SheetEdgePainter extends CustomPainter {
  const _SheetEdgePainter(this.accent, {required this.strength});

  final Color accent;

  /// 0 to 1: how much of it is there.
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = LowEndShape.radius;
    const line = LowEndShape.navigationLine;
    // How far down the sides the line goes before it is gone.
    const fade = 1.5 * radius;
    final edge = accent.withValues(alpha: strength);
    final clear = accent.withValues(alpha: 0);
    final top = Rect.fromLTWH(0, 0, size.width, fade);
    // Half as long as the tab bar's glow and fainter, so that it fades
    // less into the lines (Luigi, 28/12).
    final glow = Rect.fromLTWH(0, 0, size.width, fade / 2);
    canvas.save();
    // The glow keeps to the round corners of the line.
    canvas.clipRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(0, 0, size.width, size.height),
        topLeft: const Radius.circular(radius),
        topRight: const Radius.circular(radius),
      ),
    );
    canvas.drawRect(
      glow,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(
              alpha: NavigationEdge.glowStrength * 0.6 * strength,
            ),
            clear,
          ],
        ).createShader(glow),
    );
    canvas.restore();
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
          colors: [edge, edge, clear],
          stops: const [0, 0.3, 1],
        ).createShader(top),
    );
  }

  @override
  bool shouldRepaint(_SheetEdgePainter old) =>
      old.accent != accent || old.strength != strength;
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
