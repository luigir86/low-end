import 'package:material_ui/material_ui.dart';

import '../../app/app_navigation.dart';
import '../../app/notice.dart';
import '../../app/share_app.dart';
import '../../audio/audio_scope.dart';
import '../../l10n/app_localizations.dart';
import 'example_song.dart';
import 'song.dart';
import 'song_editor.dart';
import 'song_link.dart';

/// Opens the phone's share sheet with [song] as a message ([songMessage]);
/// where there is none the message is copied, and a notice says so.
Future<void> shareSong(BuildContext context, Song song) async {
  final l10n = AppLocalizations.of(context);
  final notices = NoticeHost.of(context);
  final names = AudioScope.of(context).settings
      .noteNames(Localizations.localeOf(context));
  if (await shareOrCopy(songMessage(song, l10n, names))) {
    notices.show(l10n.songCopied);
  }
}

/// Opens a [song] someone sent, by its link or pasted: on its page, ready to
/// be played and saved, but kept only if the player saves it. One the player
/// already has, under whatever title, is just played again. While another is
/// being written a notice says to close that first, and the link is to be
/// opened again.
void receiveSong(NavigatorState navigator, Song song) {
  final context = navigator.context;
  final l10n = AppLocalizations.of(context);
  final scope = AudioScope.of(context);
  final notices = NoticeHost.of(context);
  if (scope.songs.editing) {
    notices.show(l10n.songCloseFirst);
    return;
  }
  // Out of any page or sheet: the song is played in Harmony.
  navigator.popUntil((route) => route.isFirst);
  scope.navigation.open(AppSection.harmony);
  final mine = scope.songs.songs
      .where((s) => s.retitled(song.title) == song)
      .firstOrNull;
  if (mine == null) {
    openSongEditor(navigator, received: song);
    return;
  }
  applyOwnSong(
    mine,
    harmony: scope.harmony,
    metronome: scope.metronome,
    songs: scope.songs,
  );
  notices.show(l10n.songAlreadyMine(mine.title));
}
