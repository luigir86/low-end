import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/style.dart';
import '../../app/theme.dart';
import '../../audio/pitch.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/dial.dart';
import '../../widgets/row_controls.dart';
import 'drone_controller.dart';
import 'harmony_names.dart';

/// The chords of the progression under the Harmony circle, four bars at a
/// time as a lead sheet writes them (RF-ARM-20): in each bar the chord in
/// the key touched, and under it, always in the same place, its Roman
/// numeral. The bar playing is bronze, as its note on the circle; the bar
/// the progression starts from, and starts from again once stopped, always
/// has a bronze edge. Touching a bar starts from it while nothing plays, and
/// while it plays moves the music (and the edge) there on the next bar line;
/// only the centre of the circle stops it. A progression longer than
/// four bars is shown a line at a time, with the number of its first bar in
/// the corner (none on the first line: it plainly starts the progression),
/// and the arrows show the other lines; an arrow with no line
/// to show is hidden, its place kept so that the bars never move. While the
/// last bar of a line plays, the right arrow gives way to the chord the next
/// line starts with ("then B♭7"), which shows that line too. In the place of the
/// Player's passage strip; off, like the strip with no track, outside a
/// progression.
class ChordRow extends StatefulWidget {
  const ChordRow({super.key, required this.drone, required this.names});

  final DroneController drone;
  final NoteNames names;

  /// Bars in a line.
  static const perLine = 4;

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

  /// A touch on [bar] (RF-ARM-20), the same on every bar: while nothing
  /// plays, the progression starts from it; while it plays, the music goes
  /// there on the next bar line (the bar playing starts again from its top),
  /// and it is where the progression starts from again once stopped. Only
  /// the centre of the circle stops it, as in every section (decided by
  /// Luigi on 12/12: before, a touch on the bar playing stopped it, so the
  /// same touch went to a bar or stopped the music).
  void _tap(int bar) {
    HapticFeedback.lightImpact();
    if (!drone.isPlaying) {
      drone.setStartBar(bar);
      drone.start();
    } else {
      drone.goToBar(bar);
    }
  }

  DroneController get drone => widget.drone;

  /// The bar heard now: while it waits to go to another bar, still the one
  /// playing.
  int get _heard => drone.leavingBar ?? drone.step;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = LowEndColors.of(context);
    final scheme = theme.colorScheme;
    final steps = drone.progression.steps;
    final active = drone.voicing == DroneVoicing.progression;
    final playing = active && drone.isPlaying ? _heard : null;
    final lines = (steps.length + ChordRow.perLine - 1) ~/ ChordRow.perLine;
    final home = (playing ?? drone.startBar) ~/ ChordRow.perLine;
    if (_browsed != null &&
        (!active || (playing != null && home != _playingWhenBrowsed))) {
      _browsed = null;
    }
    final line = (_browsed ?? home).clamp(0, lines - 1);
    final from = line * ChordRow.perLine;
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Durations.short4;

    void browse(int to) => setState(() {
      _browsed = to;
      _playingWhenBrowsed = playing == null ? null : home;
    });

    String name(int bar) {
      final chord = drone.barChord(bar);
      return chordSign(
        chord,
        spell(chord.root, drone.barLetter(bar), widget.names),
      );
    }

    // While the last bar of a line of a longer progression plays, the chord
    // the next line starts with (the first bar, after the last line), in
    // the place of the right arrow: so a musician reading the line sees
    // where it goes.
    final next = (from + ChordRow.perLine) % steps.length;
    final showNext =
        playing != null &&
        lines > 1 &&
        _browsed == null &&
        !drone.goingToBar &&
        playing == from + ChordRow.perLine - 1;

    Widget cell(int bar) {
      if (bar >= steps.length) return const SizedBox.shrink();
      final lit = bar == playing;
      // The bar it starts from, stopped or playing, so that stopping holds
      // no surprise; a bar touched while it plays becomes it at once (the
      // music goes there on the bar line). A new style carries on to the bar
      // that follows without moving it.
      final start = active && bar == drone.startBar;
      final chord = drone.barChord(bar);
      final sign = name(bar);
      // The same chord as the bar before, inside the line: the repeat sign,
      // as on a lead sheet; the bar playing still shows its name.
      final repeat = bar > from && !lit && name(bar - 1) == sign;
      final ink = lit ? colors.onActiveFill : scheme.onSurface;
      final soft = lit ? colors.onActiveFill : scheme.onSurfaceVariant;
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LowEndShape.fieldRadius),
        side: BorderSide(
          color: start ? colors.activeFill : scheme.outline,
          width: start ? 2 * DialGeometry.edgeWidth : DialGeometry.edgeWidth,
        ),
      );
      return Semantics(
        key: ChordRow.barKey(bar),
        button: active,
        selected: lit,
        value: start ? l10n.chordRowStart : null,
        label:
            '${l10n.barOfBars(bar + 1, steps.length)}, '
            '${chordSymbol(chord, spell(chord.root, drone.barLetter(bar), widget.names), widget.names)}',
        excludeSemantics: true,
        child: AnimatedContainer(
          duration: motion,
          curve: Easing.standard,
          decoration: ShapeDecoration(
            color: lit ? colors.activeFill : scheme.outlineVariant,
            shape: shape,
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: shape.copyWith(side: BorderSide.none),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: active ? () => _tap(bar) : null,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 12, 6, 2),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // The chord above, the numeral under it: each
                            // always in its own place.
                            Text(
                              repeat ? ChordRow.simile : sign,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: repeat ? soft : ink,
                                fontSize: repeat
                                    ? 1.4 *
                                          (theme
                                                  .textTheme
                                                  .titleMedium
                                                  ?.fontSize ??
                                              16)
                                    : null,
                                fontWeight: lit ? FontWeight.w700 : null,
                                height: 1.2,
                              ),
                            ),
                            Text(
                              steps[bar].numeral,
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
                  // The number of the line's first bar, as at the start of
                  // each line of a score; none for the first line, which
                  // plainly starts at bar 1 (a progression of four bars
                  // then shows none).
                  if (bar == from && bar > 0)
                    Positioned(
                      left: 6,
                      top: 1,
                      child: Text(
                        '${bar + 1}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: soft,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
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
          for (var i = 0; i < ChordRow.perLine; i++) ...[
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
                      sign: name(next),
                      words: chordSymbol(
                        drone.barChord(next),
                        spell(
                          drone.barChord(next).root,
                          drone.barLetter(next),
                          widget.names,
                        ),
                        widget.names,
                      ),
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

/// The chord the next line starts with, small, in the place of the right
/// arrow while the last bar of a line plays: "then" over its name, in the
/// quiet colour of the numerals. Touching it shows the next line, as the
/// arrow does; the music goes on where it is.
class _NextChord extends StatelessWidget {
  const _NextChord({
    super.key,
    required this.then,
    required this.sign,
    required this.words,
    required this.tooltip,
    required this.onTap,
  });

  final String then;
  final String sign;
  final String words;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final soft = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      label: '$then $words',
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
                    sign,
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
