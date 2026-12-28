import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_navigation.dart';
import '../../app/notice.dart';
import '../../audio/audio_scope.dart';
import '../../l10n/app_localizations.dart';
import 'example_song.dart';
import 'song.dart';
import 'song_editor.dart';
import 'song_qr.dart';

/// Opens a [song] someone sent, by its link or pasted: on its page, ready to
/// be played and saved, but kept only if the player saves it. One the player
/// already has, under whatever title or
/// artist, is just played again. While another is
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
      .where((s) => s.retitled(song.title, artist: song.artist) == song)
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
    settings: scope.settings,
  );
  notices.show(l10n.songAlreadyMine(mine.title));
}

/// Opens the song in the QR code of [picture], chosen in the app or shared to
/// it, as [receiveSong] does; a notice says when there is none, also for the
/// null of a picture that could not be opened.
Future<void> receiveSongPicture(
  NavigatorState navigator,
  Uint8List? picture,
) async {
  final l10n = AppLocalizations.of(navigator.context);
  final notices = NoticeHost.of(navigator.context);
  final Song? song;
  try {
    song = picture == null ? null : await songFromPicture(picture);
  } on FormatException {
    notices.show(l10n.songUnreadable);
    return;
  }
  if (!navigator.mounted) return;
  if (song == null) {
    notices.show(l10n.songPictureNothing);
  } else {
    receiveSong(navigator, song);
  }
}
