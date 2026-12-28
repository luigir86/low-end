import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/style.dart';
import '../../app/theme.dart';
import '../../audio/audio_scope.dart';
import '../../audio/pitch.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/choice_menu.dart';
import '../../widgets/dial.dart';
import '../../widgets/row_controls.dart';
import '../../widgets/selected.dart';
import '../../widgets/twelve_keys.dart';
import '../harmony/chord_row.dart';
import '../harmony/harmony.dart';
import '../harmony/harmony_music.dart';
import '../harmony/harmony_names.dart';
import 'song_chords.dart';
import 'song_draft.dart';

/// How the chords of a song are written: in its key, in the player's names.
class _Writer {
  _Writer(BuildContext context, this.music)
    : names = AudioScope.of(context).settings
          .noteNames(Localizations.localeOf(context));

  final HarmonyMusic music;
  final NoteNames names;

  /// "Mi−", and "Mi minore" for screen readers.
  ({String sign, String words}) call(GiroChord c) => writtenChord(
    (root: (music.pitchClass + c.offset) % 12, quality: c.quality),
    (music.keyLetter + c.degree) % 7,
    names,
  );
}

/// The bars of the song being written, all in sight, in the lines of
/// Harmony's row (ChordRow): four to a line, or two when any holds two
/// chords. The one sounding is ivory; the one whose chord is being chosen
/// has the bronze edge.
class SongBars extends StatefulWidget {
  const SongBars({
    super.key,
    required this.draft,
    required this.bar,
    required this.half,
    required this.onChosen,
  });

  final SongDraft draft;

  /// The bar whose chord is being chosen, or null, and which half of it.
  final int? bar;
  final int half;
  final void Function(int bar, int half) onChosen;

  /// The key of the chord of [bar], or of its second half, for tests.
  static Key chordKey(int bar, [int half = 0]) => Key('songBar$bar.$half');

  /// The number written beside the line that starts with [bar], for tests.
  static Key numberKey(int bar) => Key('songBarNumber$bar');

  /// The room the page leaves beside the bars, where their numbers are.
  static const margin = 16.0;

  @override
  State<SongBars> createState() => _SongBarsState();
}

class _SongBarsState extends State<SongBars> {
  final _chosen = GlobalKey();

  @override
  void didUpdateWidget(SongBars old) {
    super.didUpdateWidget(old);
    if (widget.bar == null || widget.bar == old.bar) return;
    // The chords open under the bars and take their room: the bar chosen
    // stays in sight.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cell = _chosen.currentContext;
      if (cell == null) return;
      Scrollable.ensureVisible(
        cell,
        alignment: 0.6,
        duration: MediaQuery.disableAnimationsOf(cell)
            ? Duration.zero
            : Durations.short4,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final giro = widget.draft.giro;
    final perLine = ChordRow.barsPerLine(giro);
    final writer = _Writer(context, widget.draft.harmony.music);
    return Column(
      children: [
        for (var from = 0; from < giro.length; from += perLine) ...[
          if (from > 0) const SizedBox(height: rowGap),
          _numbered(
            context,
            // One line needs no number.
            giro.length > perLine ? from : null,
            Row(
              children: [
                for (var bar = from; bar < from + perLine; bar++) ...[
                  if (bar > from) const SizedBox(width: rowGap),
                  Expanded(
                    child: Selected(
                      listenable: widget.draft,
                      select: () => _sounding(bar),
                      builder: (context) => _bar(context, bar, writer),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// The [line] of bars with the number of its first one beside it, as in a
  /// score: in the page's margin, so that the bars stay in line with the
  /// fields over them. Screen readers hear the number with each bar.
  Widget _numbered(BuildContext context, int? bar, Widget line) {
    if (bar == null) return line;
    final theme = Theme.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        line,
        PositionedDirectional(
          start: -SongBars.margin,
          top: 0,
          bottom: 0,
          width: SongBars.margin,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${bar + 1}',
                  key: SongBars.numberKey(bar),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Which half of [bar] sounds now, or null when none does.
  int? _sounding(int bar) {
    final harmony = widget.draft.harmony;
    return harmony.isPlaying &&
            !harmony.showsWait &&
            (harmony.leavingBar ?? harmony.step) == bar
        ? harmony.heardHalf
        : null;
  }

  Widget _bar(BuildContext context, int bar, _Writer writer) {
    final scheme = Theme.of(context).colorScheme;
    final colors = LowEndColors.of(context);
    final sounding = _sounding(bar);
    final playing = sounding != null;
    final second = widget.draft.giro.secondHalf(bar);
    final chosen = widget.bar == bar;
    final edge = chosen ? 2 * DialGeometry.edgeWidth : DialGeometry.edgeWidth;
    return SizedBox(
      key: chosen ? _chosen : null,
      // With large text a little taller, as the chords in it.
      height: 56 * math.min(MediaQuery.textScalerOf(context).scale(1), 1.5),
      child: Material(
        color: playing && second == null
            ? colors.activeFill
            : scheme.outlineVariant,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LowEndShape.fieldRadius),
          side: BorderSide(
            color: chosen ? colors.activeFill : scheme.outline,
            width: edge,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _chord(
              context,
              bar,
              0,
              writer,
              lit: playing && (second == null || sounding == 0),
            ),
            if (second != null) ...[
              VerticalDivider(width: 1, color: scheme.outline),
              _chord(context, bar, 1, writer, lit: sounding == 1),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chord(
    BuildContext context,
    int bar,
    int half,
    _Writer writer, {
    required bool lit,
  }) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = LowEndColors.of(context);
    final chord = widget.draft.chord(bar, half);
    final split = widget.draft.giro.secondHalf(bar) != null;
    final chosen = widget.bar == bar && widget.half == half;
    void choose() => widget.onChosen(bar, half);
    return Expanded(
      child: Semantics(
        key: SongBars.chordKey(bar, half),
        button: true,
        selected: chosen,
        label:
            '${_barName(l10n, bar, split ? half : null)}, '
            '${writer(chord).words}',
        onTap: choose,
        excludeSemantics: true,
        child: InkWell(
          onTap: choose,
          child: Ink(
            color: lit
                ? colors.activeFill
                // In a bar of two chords, which of them is being chosen.
                : chosen && split
                ? colors.activeFill.withValues(alpha: 0.16)
                : null,
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(
                    writer(chord).sign,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: lit ? colors.onActiveFill : scheme.onSurface,
                    ),
                  ),
                  Text(
                    chord.numeral,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: lit
                          ? colors.onActiveFill
                          : scheme.onSurfaceVariant,
                    ),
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

/// "Bar 3", or "Bar 3, second chord" with the [half] of a bar of two.
String _barName(AppLocalizations l10n, int bar, int? half) => switch (half) {
  null => l10n.songBar('${bar + 1}'),
  0 => l10n.songBarFirst('${bar + 1}'),
  _ => l10n.songBarSecond('${bar + 1}'),
};

/// The chords to choose from for [bar], under the bars: one on each of the
/// twelve notes (songChords), its kind, and whether the bar holds two.
class SongChordPanel extends StatelessWidget {
  const SongChordPanel({
    super.key,
    required this.draft,
    required this.bar,
    required this.half,
    this.low = false,
    required this.onHalf,
    required this.onDone,
  });

  final SongDraft draft;
  final int bar;
  final int half;

  /// On a phone on its side, where there is no height for a line that says
  /// which bar this is: the bar itself, beside the panel, has the ring.
  final bool low;

  /// The other half of the bar is chosen, as two chords come or go.
  final ValueChanged<int> onHalf;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final giro = draft.giro;
    final split = giro.secondHalf(bar) != null;
    final half = split ? this.half : 0;
    final current = draft.chord(bar, half);
    final writer = _Writer(context, draft.harmony.music);
    final chords = songChords(minor: giro.minor, family: ChordFamily.of(giro));
    void put(GiroChord chord) => draft.setChord(bar, half, chord);
    final name = _barName(l10n, bar, split ? half : null);
    final done = IconButton(
      key: const Key('songBarDone'),
      tooltip: l10n.songBarDone,
      onPressed: onDone,
      icon: const Icon(Icons.check),
    );
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Which bar is said as the panel opens, and as another is touched.
            if (low)
              Semantics(
                container: true,
                liveRegion: true,
                label: name,
                child: const SizedBox(width: double.infinity, height: 4),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(name, style: theme.textTheme.titleMedium),
                    ),
                  ),
                  done,
                ],
              ),
            if (!low) const SizedBox(height: 4),
            TwelveKeys([
              for (final (i, chord) in chords.indexed)
                // The one on the note of the chord in the bar is that chord,
                // whatever its kind; on a note the song already has a chord
                // on, that one again.
                if (chord.offset == current.offset)
                  _key(current, writer, selected: true, strong: i < 6, put: put)
                else
                  _key(
                    giro.chords
                            .where((c) => c.offset == chord.offset)
                            .firstOrNull ??
                        chord,
                    writer,
                    strong: i < 6,
                    put: put,
                  ),
            ]),
            SizedBox(height: low ? rowGap : 16),
            LayoutBuilder(
              builder: (context, room) {
                final kind = Builder(
                  builder: (field) => LabeledField(
                    key: const Key('songChordType'),
                    label: l10n.songChordType,
                    value: chordName(l10n, current.quality),
                    fitValue: true,
                    onTap: () async {
                      final quality = await showChoiceMenu<ChordQuality>(
                        anchor: field,
                        selected: current.quality,
                        choices: [
                          for (final q in ChordQuality.values)
                            Choice(value: q, title: chordName(l10n, q)),
                        ],
                      );
                      if (quality == null) return;
                      put(GiroChord(current.degree, current.offset, quality));
                    },
                  ),
                );
                final two = RowButton(
                  key: const Key('songTwoChords'),
                  label: Text(l10n.songTwoChords),
                  toggled: split,
                  onPressed: () {
                    draft.setSplit(bar, split: !split);
                    onHalf(split ? 0 : 1);
                  },
                );
                // Side by side; one over the other where the kind of chord
                // would be too small to read (half a small phone on its side,
                // or large text).
                final width = low
                    ? room.maxWidth - kMinInteractiveDimension
                    : room.maxWidth;
                return width < MediaQuery.textScalerOf(context).scale(280)
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          kind,
                          const SizedBox(height: rowGap),
                          if (low)
                            Row(
                              children: [
                                Expanded(child: two),
                                done,
                              ],
                            )
                          else
                            two,
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(child: kind),
                          const SizedBox(width: rowGap),
                          two,
                          if (low) done,
                        ],
                      );
              },
            ),
          ],
        ),
      ),
    );
  }

  TwelveKey _key(
    GiroChord chord,
    _Writer writer, {
    required bool strong,
    required ValueChanged<GiroChord> put,
    bool selected = false,
  }) => (
    text: writer(chord).sign,
    spoken: writer(chord).words,
    strong: strong,
    selected: selected,
    onTap: () => put(chord),
  );
}
