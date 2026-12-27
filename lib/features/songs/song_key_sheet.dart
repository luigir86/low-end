import 'package:material_ui/material_ui.dart';

import '../../audio/audio_scope.dart';
import '../../audio/pitch.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/twelve_keys.dart';
import '../harmony/harmony_music.dart';
import '../harmony/harmony_names.dart';
import 'song_draft.dart';

/// Asks for the key of [draft]: major or minor, then its note, which closes
/// the sheet. Both are heard at once if Harmony plays.
Future<void> showSongKeySheet(
  BuildContext context,
  SongDraft draft, {
  String? title,
}) {
  final wasMinor = draft.giro.minor;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _KeySheet(draft, title: title, wasMinor: wasMinor),
  );
}

class _KeySheet extends StatelessWidget {
  const _KeySheet(this.draft, {required this.title, required this.wasMinor});

  final SongDraft draft;
  final String? title;

  /// Whether the key was minor when the sheet opened.
  final bool wasMinor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: ListenableBuilder(
          listenable: draft,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title ?? l10n.songKey,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, label: Text(l10n.songKeyMajor)),
                  ButtonSegment(value: true, label: Text(l10n.songKeyMinor)),
                ],
                selected: {draft.giro.minor},
                onSelectionChanged: (s) => draft.setMinor(s.single),
              ),
              // Else it would look as if nothing had happened.
              if (draft.giro.minor != wasMinor &&
                  draft.giro != SongDraft.blank(minor: draft.giro.minor))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    l10n.songChordsStay,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              TwelveKeys([
                for (var note = 0; note < 12; note++)
                  (
                    text: _tonic(context, note, minor: draft.giro.minor),
                    spoken: songKeyName(context, note, minor: draft.giro.minor),
                    strong: true,
                    selected: note == draft.song.pitchClass,
                    onTap: () {
                      draft.setKey(note);
                      Navigator.of(context).pop();
                    },
                  ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// The key on [pitchClass] written out as Harmony spells it: "Sol maggiore",
/// "Re♭ maggiore", "Do♯ minore".
String songKeyName(
  BuildContext context,
  int pitchClass, {
  required bool minor,
}) => writtenKey(
  _tonic(context, pitchClass, minor: minor),
  _names(context),
  minor: minor,
);

String _tonic(BuildContext context, int pitchClass, {required bool minor}) {
  final music = HarmonyMusic(
    pitchClass: pitchClass,
    voicing: HarmonyVoicing.progression,
    giro: SongDraft.blank(minor: minor),
    flats: AudioScope.of(context).harmony.music.flats,
  );
  return spell(pitchClass, music.keyLetter, _names(context));
}

NoteNames _names(BuildContext context) =>
    AudioScope.of(context).settings.noteNames(Localizations.localeOf(context));
