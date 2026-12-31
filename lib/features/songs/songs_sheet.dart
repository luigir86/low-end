import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/install_app.dart';
import '../../app/install_button.dart';
import '../../app/notice.dart';
import '../../app/theme.dart';
import '../../audio/audio_scope.dart';
import '../../audio/pitch.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/choice_menu.dart';
import '../../widgets/row_controls.dart';
import '../../widgets/section_group.dart';
import '../../widgets/section_icons.dart';
import '../harmony/harmony.dart';
import '../harmony/harmony_names.dart';
import '../harmony/harmony_setup.dart';
import '../harmony/harmony_styles.dart';
import '../metronome/time_signature.dart';
import 'example_song.dart';
import 'receive_song.dart';
import 'song.dart';
import 'song_editor.dart';
import 'song_link.dart';
import 'song_share_page.dart';

/// The songs, in two pages: the examples and the player's own, which opens
/// first when one of them is on screen. Choosing a song applies it and
/// closes the list.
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
      return SafeArea(
        child: FractionallySizedBox(
          // Always the same height, whatever the page holds: it must not
          // jump from one to the other.
          heightFactor: 0.85,
          child: DefaultTabController(
            length: 2,
            initialIndex: scope.songs.ownPlaying(scope.harmony.music) == null
                ? 0
                : 1,
            child: Column(
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.songsTitle,
                    style: Theme.of(sheet).textTheme.titleLarge,
                  ),
                ),
                TabBar(
                  tabs: [
                    Tab(text: l10n.songsExamples),
                    Tab(text: l10n.songsMine),
                  ],
                ),
                const Expanded(
                  child: TabBarView(children: [_ExampleSongs(), _OwnSongs()]),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ExampleSongs extends StatelessWidget {
  const _ExampleSongs();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scope = AudioScope.of(context);
    final names = scope.settings.noteNames(Localizations.localeOf(context));
    final open = switch (scope.songs.playing(scope.harmony.music)) {
      (:final title, own: false) => title,
      _ => null,
    };
    return SingleChildScrollView(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: _Hint(),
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
                      selected: song.title == open,
                      selectedColor: Theme.of(context).colorScheme.onSurface,
                      trailing: song.title == open ? const _OpenMark() : null,
                      title: Text(song.title),
                      isThreeLine: true,
                      // Who made it known, the harmony, then the preset.
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${song.artist}\n'
                            '${progressionShort(l10n, song.progression)} · '
                            '${_songKey(song, names)}',
                          ),
                          _Preset(
                            signature: song.signature,
                            bpm: song.bpm,
                            style: song.style,
                          ),
                        ],
                      ),
                      onTap: () {
                        applySong(
                          song,
                          harmony: scope.harmony,
                          metronome: scope.metronome,
                          songs: scope.songs,
                          settings: scope.settings,
                        );
                        Navigator.of(context).pop();
                      },
                    ),
              ],
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// The player's own songs, the newest first, under the two ways to get one:
/// writing it, or taking one that someone sent.
class _OwnSongs extends StatelessWidget {
  const _OwnSongs();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scope = AudioScope.of(context);
    final names = scope.settings.noteNames(Localizations.localeOf(context));
    return ListenableBuilder(
      listenable: scope.songs,
      builder: (context, _) {
        final songs = scope.songs.songs;
        final open = scope.songs.ownPlaying(scope.harmony.music);
        // Only the songs in sight are built: writing out the chords of a
        // hundred of them would be felt.
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('newSong'),
                        onPressed: () {
                          final navigator = Navigator.of(context)..pop();
                          openSongEditor(navigator, blank: true);
                        },
                        icon: const Icon(Icons.add),
                        label: _whole(l10n.songNew),
                      ),
                    ),
                    const SizedBox(width: rowGap),
                    Expanded(
                      child: Builder(
                        builder: (button) => OutlinedButton.icon(
                          key: const Key('importSong'),
                          onPressed: () => _import(button),
                          icon: const Icon(Icons.file_download_outlined),
                          label: _whole(l10n.songImport),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (songs.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 16, 32, 32),
                  child: Text(
                    l10n.songsMineEmpty,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else ...[
              if (safariMayForget(scope.install))
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                  sliver: SliverToBoxAdapter(child: _SafariNote()),
                ),
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                sliver: SliverToBoxAdapter(child: _Hint()),
              ),
              SliverList.builder(
                itemCount: songs.length,
                itemBuilder: (context, i) => GroupBlock(
                  first: i == 0,
                  last: i == songs.length - 1,
                  child: _OwnSongTile(
                    song: songs[i],
                    names: names,
                    open: songs[i] == open,
                  ),
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
          ],
        );
      },
    );
  }

  /// Asks where the song is: in a picture with its QR code, or in a message
  /// copied from a chat.
  Future<void> _import(BuildContext button) async {
    final l10n = AppLocalizations.of(button);
    final pictures = AudioScope.of(button).songPictures;
    final navigator = Navigator.of(button);
    final fromPicture = await showChoiceMenu<bool>(
      anchor: button,
      selected: null,
      choices: [
        Choice(
          value: true,
          title: l10n.songImportPicture,
          leading: const Icon(Icons.qr_code_2),
        ),
        Choice(
          value: false,
          title: l10n.songImportLink,
          leading: const Icon(Icons.content_paste),
        ),
      ],
    );
    if (fromPicture == null || !button.mounted) return;
    if (!fromPicture) return _paste(button);
    // Nothing awaited between the touch and the chooser: see pick.
    final picture = await pictures.pick();
    if (picture != null && navigator.mounted) {
      await receiveSongPicture(navigator, picture);
    }
  }

  /// Asks for the link, or the whole message copied from a chat, in a field
  /// that shows what was pasted and the song found in it (Luigi, 29/12: the
  /// clipboard read unseen opened what he had not meant). Nothing is kept
  /// until the player saves it.
  Future<void> _paste(BuildContext context) async {
    final navigator = Navigator.of(context);
    final l10n = AppLocalizations.of(context);
    final book = AudioScope.of(context).songs;
    final notices = NoticeHost.of(context);
    final songs = await showDialog<List<Song>>(
      context: context,
      builder: (_) => const _LinkDialog(),
    );
    if (songs == null) return;
    // One opens on its page, to be heard before it is kept; a whole
    // message of them is the player's own list, carried here to be kept.
    if (songs.length > 1) {
      notices.show(l10n.songsAdded(book.addAll(songs)));
    } else if (navigator.mounted) {
      receiveSong(navigator, songs.single);
    }
  }
}

/// The field where the link of a song is pasted, with a button that pastes
/// it in one touch; under it the song found, or why there is none; the
/// titles, for a message with more than one. Open (Save, for more) gives
/// the songs back.
class _LinkDialog extends StatefulWidget {
  const _LinkDialog();

  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  final _text = TextEditingController();
  List<Song> _songs = const [];
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _read() {
    final l10n = AppLocalizations.of(context);
    final text = _text.text.trim();
    var songs = const <Song>[];
    String? error;
    if (text.isNotEmpty) {
      songs = songsFromMessage(text);
      if (songs.isEmpty) {
        try {
          if (songFromMessage(text) == null) error = l10n.songLinkNone;
        } on FormatException {
          error = l10n.songUnreadable;
        }
      }
    }
    setState(() {
      _songs = songs;
      _error = error;
    });
  }

  Future<void> _pasteNow() async {
    final text = await _clipboardText();
    if (!mounted) return;
    if (text == null || text.trim().isEmpty) {
      setState(() => _error = AppLocalizations.of(context).songPasteNothing);
      return;
    }
    _text.text = text;
    _read();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final names = AudioScope.of(context).settings
        .noteNames(Localizations.localeOf(context));
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final song = _songs.length == 1 ? _songs.single : null;
    final many = _songs.length > 1;
    return AlertDialog(
      title: Text(l10n.songLinkTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('songLinkField'),
              controller: _text,
              minLines: 1,
              maxLines: 4,
              keyboardType: TextInputType.url,
              onChanged: (_) => _read(),
              decoration: InputDecoration(
                labelText: l10n.songLinkField,
                errorText: _error,
                errorMaxLines: 3,
                suffixIcon: IconButton(
                  key: const Key('songLinkPaste'),
                  tooltip: MaterialLocalizations.of(context).pasteButtonLabel,
                  onPressed: _pasteNow,
                  icon: const Icon(Icons.content_paste),
                ),
              ),
            ),
            if (song != null) ...[
              const SizedBox(height: 16),
              Text(song.title, style: theme.textTheme.titleMedium),
              if (song.artist.isNotEmpty) Text(song.artist, style: muted),
              Text(songSummary(l10n, song, names), style: muted),
            ],
            if (many) ...[
              const SizedBox(height: 16),
              Text(
                l10n.songsFound(_songs.length),
                style: theme.textTheme.titleMedium,
              ),
              Text(_songs.map((s) => s.title).join(', '), style: muted),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        TextButton(
          key: const Key('songLinkOpen'),
          onPressed: _songs.isEmpty
              ? null
              : () => Navigator.of(context).pop(_songs),
          child: Text(many ? l10n.takeSave : l10n.songLinkOpen),
        ),
      ],
    );
  }
}

/// In a tab of Safari: the songs may go after a week without opening the
/// app, and the installed app keeps them.
class _SafariNote extends StatelessWidget {
  const _SafariNote();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final install = AudioScope.of(context).install;
    return Card.outlined(
      key: const Key('songsSafariNote'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.songsSafariNote, style: theme.textTheme.bodyMedium),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('songsInstall'),
                onPressed: () => installLowEndFrom(context, install),
                child: Text(l10n.installButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the list is for, over the songs of both pages.
class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      AppLocalizations.of(context).songsHint,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// The [words] of a button on one line, smaller where they do not fit: the
/// two buttons stay as high as each other.
Widget _whole(String words) =>
    FittedBox(fit: BoxFit.scaleDown, child: Text(words, softWrap: false));

/// The text copied, or null: nothing copied, a picture, or a browser that
/// does not let the page read it.
Future<String?> _clipboardText() async {
  try {
    return (await Clipboard.getData(Clipboard.kTextPlain))?.text;
  } on Exception {
    return null;
  }
}

/// The tick of the song on screen, as in the menus; the line says by itself
/// to a screen reader that it is the one chosen.
class _OpenMark extends StatelessWidget {
  const _OpenMark();

  @override
  Widget build(BuildContext context) =>
      Icon(Icons.check, color: LowEndColors.of(context).activeFill);
}

class _OwnSongTile extends StatelessWidget {
  const _OwnSongTile({
    required this.song,
    required this.names,
    required this.open,
  });

  final Song song;
  final NoteNames names;

  /// Whether it is the one on screen.
  final bool open;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scope = AudioScope.of(context);
    return ListTile(
      key: ValueKey('own-${song.title}'),
      selected: open,
      selectedColor: Theme.of(context).colorScheme.onSurface,
      title: Text(song.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      isThreeLine: true,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (song.artist.isNotEmpty)
            Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(
            songSummary(l10n, song, names),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          _Preset(signature: song.signature, bpm: song.bpm, style: song.style),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (open) const _OpenMark(),
          IconButton(
            tooltip: l10n.songShareOne(song.title),
            onPressed: () => shareSong(context, song),
            icon: const Icon(Icons.share_outlined),
          ),
          _OwnSongMenu(song: song),
        ],
      ),
      onTap: () {
        applyOwnSong(
          song,
          harmony: scope.harmony,
          metronome: scope.metronome,
          songs: scope.songs,
          settings: scope.settings,
        );
        Navigator.of(context).pop();
      },
    );
  }
}

/// What else can be done to one of the player's songs without choosing it
/// first: open its page, copy it, delete it (Luigi, 29/12: on the page alone
/// he had not found Delete).
class _OwnSongMenu extends StatelessWidget {
  const _OwnSongMenu({required this.song});

  final Song song;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colours = Theme.of(context).colorScheme;
    PopupMenuItem<VoidCallback> item(
      Key key,
      VoidCallback run,
      IconData icon,
      String words, {
      bool loses = false,
    }) {
      // Delete in the colour of errors, as every button that deletes.
      final ink = loses ? colours.error : null;
      return PopupMenuItem(
        key: key,
        value: run,
        child: Row(
          children: [
            Icon(icon, color: ink ?? colours.onSurfaceVariant),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                words,
                style: ink == null ? null : TextStyle(color: ink),
              ),
            ),
          ],
        ),
      );
    }

    return PopupMenuButton<VoidCallback>(
      key: ValueKey('ownMore-${song.title}'),
      tooltip: l10n.songMoreOne(song.title),
      onSelected: (run) => run(),
      itemBuilder: (_) => [
        item(
          const Key('ownEdit'),
          () => _edit(context),
          Icons.edit_outlined,
          l10n.songEdit,
        ),
        item(
          const Key('ownDuplicate'),
          () => _duplicate(context),
          Icons.content_copy,
          l10n.songDuplicate,
        ),
        const PopupMenuDivider(),
        item(
          const Key('ownDelete'),
          () => _delete(context),
          Icons.delete_outline,
          l10n.takeDelete,
          loses: true,
        ),
      ],
    );
  }

  /// Plays it, as a touch on the line, and opens its page.
  void _edit(BuildContext context) {
    final scope = AudioScope.of(context);
    applyOwnSong(
      song,
      harmony: scope.harmony,
      metronome: scope.metronome,
      songs: scope.songs,
      settings: scope.settings,
    );
    final navigator = Navigator.of(context)..pop();
    openSongEditor(navigator);
  }

  /// The copy goes on top of the list, under a free title ("Ballad 2").
  void _duplicate(BuildContext context) {
    final copy = AudioScope.of(context).songs.save(song);
    NoticeHost.of(context)
        .show(AppLocalizations.of(context).songSaved(copy.title));
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final songs = AudioScope.of(context).songs;
    final notices = NoticeHost.of(context);
    final sure = await askAboutSong(
      context,
      title: l10n.songDeleteQuestion(song.title),
      no: MaterialLocalizations.of(context).cancelButtonLabel,
      yes: l10n.takeDelete,
      loses: true,
    );
    if (!sure) return;
    songs.delete(song.title);
    notices.show(l10n.songDeleted(song.title));
  }
}

/// How a song is played: its tempo beside the metronome, and its style
/// beside the picture the style menu shows for it.
class _Preset extends StatelessWidget {
  const _Preset({
    required this.signature,
    required this.bpm,
    required this.style,
  });

  final TimeSignature signature;
  final int bpm;
  final HarmonyStyle style;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final size = (theme.textTheme.bodyMedium?.fontSize ?? 14) * 1.3;
    // The time signature, only when it is not the usual 4/4: "2/4 · ♩ = 160".
    final meter = signature == TimeSignature.fourFour
        ? ''
        : '${signature.label} · ';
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
    // Where both do not fit on a line, the style goes below as a whole.
    return Wrap(
      spacing: 16,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text.rich(
          TextSpan(
            children: [
              picture(const SectionIcon(SectionGlyph.metronome)),
              TextSpan(text: '$meter${signature.beatUnit.symbol} = $bpm'),
            ],
          ),
        ),
        Text.rich(
          TextSpan(
            children: [
              picture(styleIconOf(style)),
              TextSpan(text: styleNameOf(l10n, style)),
            ],
          ),
        ),
      ],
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
