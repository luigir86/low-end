import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../audio/audio_scope.dart';
import '../../audio/pitch.dart';
import '../../l10n/app_localizations.dart';
import 'fifths_ring.dart';
import 'harmony.dart';
import 'harmony_controller.dart';
import 'harmony_names.dart';

/// Tells what each Roman numeral of the progression stands for, and what
/// the colours of the circle mean. Opened from the style menu's legend.
Future<void> showKeySheet(BuildContext context) {
  final scope = AudioScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        child: ListenableBuilder(
          listenable: Listenable.merge([scope.harmony, scope.settings]),
          builder: (context, _) => _KeySheet(
            harmony: scope.harmony,
            names: scope.settings.noteNames(Localizations.localeOf(context)),
          ),
        ),
      ),
    ),
  );
}

class _KeySheet extends StatelessWidget {
  const _KeySheet({required this.harmony, required this.names});

  final HarmonyController harmony;
  final NoteNames names;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final disc = LowEndColors.of(context).disc;
    final showsKey = harmony.music.showsKey;
    // Each chord once, in the order of the progression: the circle of fifths
    // has vi (Am7) and VI, the A7 that turns it around.
    final seen = <(String, ChordQuality)>{};
    final steps = [
      for (final s in harmony.music.giro.chords)
        if (seen.add((s.numeral, s.quality))) s,
    ];
    Widget heading(String text) => Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          text,
          style: theme.textTheme.titleMedium?.copyWith(color: colors.primary),
        ),
      ),
    );
    Widget swatch(Color fill, String text, {Color? border, Color? mark}) =>
        ListTile(
          dense: true,
          leading: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill,
              border: border == null
                  ? null
                  : Border.all(color: border, width: 1.2),
            ),
            alignment: Alignment.center,
            child: mark == null
                ? null
                : CircleAvatar(radius: 3.5, backgroundColor: mark),
          ),
          title: Text(text),
        );
    Widget note(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showsKey) ...[
          heading(l10n.keySheetTitle(keyName(harmony, names))),
          for (final s in steps)
            ListTile(
              // Each chord has its own row: vi for Am7, VI for A7, and in
              // Rhythm changes two on I, Cmaj7 and C7.
              key: ValueKey('degree-${s.numeral}-${s.quality.name}'),
              leading: SizedBox(
                width: 40,
                child: Text(
                  s.numeral,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              title: Text(stepName(l10n, s, minor: harmony.music.keyIsMinor)),
              // In the signs of the dial ("B−7"), read aloud in words.
              subtitle: Builder(
                builder: (_) {
                  final chord = (
                    root: (harmony.music.note.pitchClass + s.offset) % 12,
                    quality: s.quality,
                  );
                  final root = spell(
                    chord.root,
                    (harmony.music.keyLetter + s.degree) % 7,
                    names,
                  );
                  return Text(
                    chordSign(chord, root),
                    semanticsLabel: chordSpoken(chord, root, names),
                  );
                },
              ),
            ),
        ],
        heading(l10n.legendTitle),
        swatch(
          LowEndColors.of(context).activeFill,
          l10n.legendRoot,
          border: colors.onSurface,
        ),
        swatch(colors.secondary, l10n.legendChord, border: colors.onSurface),
        swatch(
          colors.outlineVariant,
          l10n.legendDegrees,
          border: colors.outline,
        ),
        swatch(RingShades.receded(colors, disc), l10n.legendOutOfKey),
        // The dot as the circle draws it, on a segment of the key.
        swatch(
          colors.outlineVariant,
          l10n.legendTonic,
          border: colors.outline,
          mark: LowEndColors.of(context).pressFill,
        ),
        note(l10n.legendIntervals),
        note(l10n.legendTab),
        note(l10n.legendBars),
        const SizedBox(height: 16),
      ],
    );
  }
}
