import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../audio/audio_scope.dart';
import '../../audio/pitch.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/section_group.dart';
import '../../widgets/section_icons.dart';
import '../metronome/time_signature.dart';
import '../songs/example_song.dart';
import 'fifths_ring.dart';
import 'harmony.dart';
import 'harmony_controller.dart';
import 'harmony_names.dart';
import 'harmony_panel.dart';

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
    Widget swatch(Color fill, String text, {Color? border}) => ListTile(
      dense: true,
      leading: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fill,
          border: border == null ? null : Border.all(color: border, width: 1.2),
        ),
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
              title: Text(
                degreeName(l10n, s.degree, minor: harmony.music.keyIsMinor),
              ),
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
                    semanticsLabel: chordSymbol(chord, root, names),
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
        note(l10n.legendTonic),
        note(l10n.legendIntervals),
        note(l10n.legendTab),
        note(l10n.legendBars),
        const SizedBox(height: 16),
      ],
    );
  }
}

/// The list of example songs; choosing one applies it and closes the list.
Future<void> showSongsSheet(BuildContext context) {
  final scope = AudioScope.of(context);
  // A jazz standard may be chosen: its double bass is read meanwhile.
  scope.harmony.prepareBass();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheet) {
      final l10n = AppLocalizations.of(sheet);
      final names = scope.settings.noteNames(Localizations.localeOf(sheet));
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.songsTitle,
                  style: Theme.of(sheet).textTheme.titleLarge,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text(
                  l10n.songsSubtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(sheet).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(sheet).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              // The sections of the progression menu, in the same order.
              for (final section in _songSections())
                SectionGroup(
                  title: progressionSectionName(l10n, section),
                  grouped: true,
                  children: [
                    for (final song in exampleSongs)
                      if (song.progression.section == section)
                        ListTile(
                          key: ValueKey('song-${song.title}'),
                          title: Text(song.title),
                          // Who made it known, the harmony, then the preset:
                          // the metronome's tempo and the piano's style, with
                          // the pictures of the metronome's tab and of the
                          // style menu.
                          isThreeLine: true,
                          subtitle: _SongPreset(song: song, names: names),
                          onTap: () {
                            applySong(
                              song,
                              harmony: scope.harmony,
                              metronome: scope.metronome,
                            );
                            Navigator.of(sheet).pop();
                          },
                        ),
                  ],
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}

/// What a song sets, under its title: who made it known, its progression
/// and key, then its tempo beside the metronome and its style beside the
/// picture the style menu shows for it.
class _SongPreset extends StatelessWidget {
  const _SongPreset({required this.song, required this.names});

  final ExampleSong song;
  final NoteNames names;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium;
    final size = (style?.fontSize ?? 14) * 1.3;
    // The time signature, only when it is not the usual 4/4: "2/4 · ♩ = 160".
    final s = song.signature;
    final meter = s == TimeSignature.fourFour ? '' : '${s.label} · ';
    WidgetSpan picture(Widget icon) => WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: 6),
        child: IconTheme.merge(
          data: IconThemeData(
            size: size,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          child: icon,
        ),
      ),
    );
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text:
                '${song.artist}\n'
                '${progressionShort(l10n, song.progression)} · '
                '${_songKey(song, names)}\n',
          ),
          picture(const SectionIcon(SectionGlyph.metronome)),
          TextSpan(text: '$meter${s.beatUnit.symbol} = ${song.bpm}'),
          const WidgetSpan(child: SizedBox(width: 16)),
          picture(styleIconOf(song.style)),
          TextSpan(text: styleNameOf(l10n, song.style)),
        ],
      ),
      maxLines: 3,
    );
  }
}

String _songKey(ExampleSong song, NoteNames names) {
  final tonic = Note(song.pitchClass, 4).name(names);
  return writtenKey(tonic, names, minor: song.progression.minor);
}

/// The sections of the example songs, in the order of the progression menu.
List<ProgressionSection> _songSections() => [
  for (final section in ProgressionSection.values)
    if (exampleSongs.any((s) => s.progression.section == section)) section,
];
