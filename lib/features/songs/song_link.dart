import '../../app/share_app.dart';
import '../../audio/pitch.dart';
import '../../l10n/app_localizations.dart';
import '../harmony/harmony_music.dart';
import '../harmony/harmony_names.dart';
import '../harmony/harmony_styles.dart';
import 'song.dart';

// A song travels as a message: its chords, for whoever reads it, and a link
// with all of it, for whoever plays it in Low End. No file and no server:
// the song is in the link itself.

/// The small page of the web app a shared song opens (web/song.html): it
/// sends the song on to the Android app, or plays it in the browser. The
/// song is after the "#", the part of an address a browser never sends to
/// the site.
const songPageUrl = '${webAppUrl}song.html';

/// The link that carries [song].
String songLink(Song song) => '$songPageUrl#${_query(song)}';

/// The page of [song] in the web app, as its address has it after the "#".
Uri songRoute(Song song) => Uri.parse('/song?${_query(song)}');

String _query(Song song) => [
  for (final MapEntry(:key, :value) in song.toFields(forLink: true).entries)
    '$key=${_escaped('$value')}',
].join('&');

/// [text] with every sign escaped at which a chat may end a link: also the
/// few that a web address allows ("Don't stop (live)!"), but not "/", which
/// no chat trips on ("4/4").
String _escaped(String text) =>
    Uri.encodeComponent(text)
        .replaceAll('%2F', '/')
        .replaceAllMapped(
          RegExp(r"[!'()*~]"),
          (sign) =>
              '%${sign[0]!.codeUnitAt(0).toRadixString(16).toUpperCase()}',
        );

/// Whether the app was opened with the link of a song: `lowend://song?title=…`
/// in the Android app, `…/low-end/#/song?title=…` in the web app.
bool isSongLink(Uri uri) =>
    (uri.scheme == 'lowend' && uri.host == 'song') || uri.path == '/song';

/// The song in [uri], or null when it is no link of a song (see
/// [isSongLink]); throws a [FormatException] when it is one, but cannot be
/// read (a later version may write songs this one does not know).
Song? songFromUri(Uri uri) => isSongLink(uri) ? _read(uri.query) : null;

final _links = RegExp(r'(?:/song\.html#|lowend://song/?\?|#/song\?)(\S*[\w%])');

/// The song in a message copied from a chat, by its link, without the full
/// stop or the bracket someone wrote after it; null when there is none.
/// Throws a [FormatException] when the link cannot be read.
Song? songFromMessage(String message) {
  final link = _links.firstMatch(message);
  return link == null ? null : _read(link[1]!);
}

/// The songs of a whole message, one link each, as [songsMessage] writes
/// them; the links that cannot be read are left out.
List<Song> songsFromMessage(String message) => [
  for (final link in _links.allMatches(message)) ?_readOrNull(link[1]!),
];

Song? _readOrNull(String query) {
  try {
    return _read(query);
  } on FormatException {
    return null;
  }
}

/// All the player's [songs] in a message, to carry them from the browser to
/// the installed app, or to keep them somewhere: a title and a link each.
String songsMessage(List<Song> songs) =>
    [for (final song in songs) '${song.signedTitle}\n${songLink(song)}']
        .join('\n\n');

Song _read(String query) {
  try {
    return Song.fromFields(Uri.splitQueryString(query));
  } on ArgumentError {
    throw const FormatException('The link is cut or written wrongly.');
  }
}

/// What the player sends: the title and the artist, the chords in the sender's own note
/// names (four bars to a line), how it is played, and the link.
String songMessage(Song song, AppLocalizations l10n, NoteNames names) {
  final bars = giroChords(songMusic(song), names).split(' | ');
  return [
    song.signedTitle,
    for (var i = 0; i < bars.length; i += 4) bars.sublist(i, i + 4).join(' | '),
    '${song.signature.label} · ${l10n.bpmValue('${song.bpm}')} · '
        '${styleNameOf(l10n, song.style)}',
    '',
    songLink(song),
  ].join('\n');
}

/// What [song] is in a line, as the examples say it: "Blues · F major", or
/// by its length when its chords are none of the menu's, "12 bars · F major".
/// The chords themselves, up to twenty-four, are for its page.
String songSummary(AppLocalizations l10n, Song song, NoteNames names) {
  final music = songMusic(song);
  final tonic = spell(song.pitchClass, music.keyLetter, names);
  final what = switch (music.progression) {
    final p? => progressionShort(l10n, p),
    null => l10n.songBarsCount('${song.giro.length}'),
  };
  return '$what · ${writtenKey(tonic, names, minor: song.giro.minor)}';
}

/// The music of [song], to write its chords and key out.
HarmonyMusic songMusic(Song song) => HarmonyMusic(
  pitchClass: song.pitchClass,
  voicing: HarmonyVoicing.progression,
  giro: song.giro,
  flats: {if (song.flat) song.pitchClass},
);
