import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:shared_preferences/shared_preferences.dart';

import '../harmony/harmony.dart';
import '../harmony/harmony_music.dart';
import 'song.dart';

/// The song Harmony was set by: its title, and whether it is one of the
/// player's own or an example.
typedef LoadedSong = ({String title, bool own});

/// The songs the player wrote, kept on the phone, and which song Harmony was
/// set by last, an example or one of them. The titles are all different, those
/// of the examples included and capitals aside: a title is enough to say
/// which song.
class SongBook extends ChangeNotifier {
  /// Reads the songs kept on the phone; without a store nothing is kept
  /// (tests).
  SongBook([this._prefs]) {
    final kept = _prefs?.get(_songsKey);
    if (kept is List) {
      for (final text in kept.whereType<String>()) {
        try {
          final fields = jsonDecode(text);
          if (fields is! Map) throw const FormatException('not a song');
          _songs.add(Song.fromFields(fields));
        } on FormatException catch (error) {
          // Written by a later version, perhaps: not shown, not lost.
          debugPrint('A song could not be read: $error');
          _unread.add(text);
        }
      }
    }
    final loaded = _prefs?.get(_loadedKey);
    if (loaded is String && loaded.length > 1) {
      _loaded = (title: loaded.substring(1), own: loaded.startsWith('+'));
    }
  }

  static const _songsKey = 'songs';

  /// The title of the song loaded, after "+" for one of the player's own or
  /// "-" for an example.
  static const _loadedKey = 'song_loaded';

  final SharedPreferences? _prefs;
  final _songs = <Song>[];
  final _unread = <String>[];
  LoadedSong? _loaded;

  /// The player's own songs, the newest first.
  List<Song> get songs => List.unmodifiable(_songs);

  static bool _same(String title, String other) =>
      title.toLowerCase() == other.toLowerCase();

  /// The player's own song called [title], capitals aside, or null.
  Song? named(String title) =>
      _songs.where((s) => _same(s.title, title)).firstOrNull;

  /// Whether the page of a song is open: what it writes is not yet saved, and
  /// a song coming from outside must not take its place.
  var editing = false;

  /// Keeps [song], in the place of the one called [replacing] or as a new
  /// one, on top; under a title still free (see [freeTitle]). Returns it as
  /// kept.
  Song save(Song song, {String? replacing}) {
    final kept = song.retitled(freeTitle(song.title, but: replacing));
    final at = _songs.indexWhere((s) => s.title == replacing);
    if (at < 0) {
      _songs.insert(0, kept);
    } else {
      _songs[at] = kept;
    }
    _write();
    if (_loaded == (title: replacing ?? '', own: true)) {
      load(kept.title, own: true);
    }
    notifyListeners();
    return kept;
  }

  /// Deletes the player's own song called [title]. Harmony keeps its chords.
  void delete(String title) {
    _songs.removeWhere((s) => s.title == title);
    _write();
    if (_loaded == (title: title, own: true)) leave();
    notifyListeners();
  }

  /// Harmony now plays the song called [title], one of the player's [own] or
  /// an example.
  void load(String title, {required bool own}) =>
      _setLoaded((title: title, own: own));

  /// What Harmony plays is no song any more: a progression was chosen.
  void leave() => _setLoaded(null);

  void _setLoaded(LoadedSong? loaded) {
    _loaded = loaded;
    _keep(
      loaded == null
          ? _prefs?.remove(_loadedKey)
          : _prefs?.setString(
              _loadedKey,
              '${loaded.own ? '+' : '-'}${loaded.title}',
            ),
    );
    notifyListeners();
  }

  /// The song [music] is, as long as it still has the chords of the one
  /// loaded last: in another key, or slower, it is still that song; with
  /// other chords, whoever set them, it is not.
  LoadedSong? playing(HarmonyMusic music) {
    final loaded = _loaded;
    if (loaded == null || !music.showsKey) return null;
    final giro = loaded.own
        ? named(loaded.title)?.giro
        : exampleSongs
              .where((s) => s.title == loaded.title)
              .firstOrNull
              ?.progression
              .giro;
    return giro == music.giro ? loaded : null;
  }

  /// The player's own song [music] is (see [playing]), or null.
  Song? ownPlaying(HarmonyMusic music) => switch (playing(music)) {
    (:final title, own: true) => named(title),
    _ => null,
  };

  /// [title], or "[title] 2", 3… when a song other than [but] has it.
  String freeTitle(String title, {String? but}) {
    bool taken(String t) =>
        !(but != null && _same(t, but)) &&
        (named(t) != null || exampleSongs.any((s) => _same(s.title, t)));
    if (!taken(title)) return title;
    // "Stand by Me 2" goes on to 3, not to "Stand by Me 2 2"; "Route 66",
    // whose number is its own, to "Route 66 2".
    final unnumbered = title.replaceFirst(RegExp(r' \d+$'), '');
    final base = taken(unnumbered) ? unnumbered : title;
    for (var n = 2; ; n++) {
      final number = ' $n';
      final room = Song.titleLength - number.length;
      final numbered = '${base.characters.take(room).toString().trim()}$number';
      if (!taken(numbered)) return numbered;
    }
  }

  void _write() => _keep(
    _prefs?.setStringList(_songsKey, [
      for (final song in _songs) jsonEncode(song.toFields()),
      ..._unread,
    ]),
  );

  /// Saves in the background, as the settings do.
  void _keep(Future<bool>? write) {
    write?.catchError((Object error) {
      debugPrint('The songs could not be saved: $error');
      return false;
    });
  }
}
