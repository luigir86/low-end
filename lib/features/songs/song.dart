import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

import '../harmony/giro_text.dart';
import '../harmony/harmony.dart';
import '../harmony/harmony_setup.dart';
import '../metronome/metronome_controller.dart';
import '../metronome/time_signature.dart';

/// A song of the player's own: a title and all that Harmony and the
/// metronome need to play it. Its giro is part of it, not something to make
/// and keep apart: another song with the same chords has its own.
///
/// Written as named fields in words a musician reads ([toFields]): the same
/// ones on the phone, in the link that shares it and in the actions of an
/// assistant.
@immutable
class Song {
  const Song({
    required this.title,
    this.artist = '',
    required this.pitchClass,
    bool flat = false,
    required this.giro,
    required this.bpm,
    this.signature = TimeSignature.fourFour,
    this.style = HarmonyStyle.beat,
  }) : flat = flat && (pitchClass == 1 || pitchClass == 6);

  /// Reads what [toFields] wrote; the numbers may come as text, as in a
  /// link. Without a time signature or a style, 4/4 struck on every beat.
  /// Throws a [FormatException] naming the field that is missing or wrong.
  factory Song.fromFields(Map<Object?, Object?> fields) {
    T named<T>(String name, Iterable<T> values, String Function(T) id, T or) {
      final text = fields[name];
      if (text == null) return or;
      return values.where((v) => id(v) == text).firstOrNull ??
          (throw FormatException(
            '"$name" must be one of ${values.map(id).join(', ')}.',
          ));
    }

    final title = tidyTitle('${fields['title'] ?? ''}');
    if (title.isEmpty) throw const FormatException('"title" is missing.');
    final key = RegExp(r'^([A-G])([b#]?)(m?)$').firstMatch(
      '${fields['key'] ?? ''}'.replaceAll('♭', 'b').replaceAll('♯', '#'),
    );
    if (key == null) {
      throw const FormatException('"key" must be a key such as G, Bb or F#m.');
    }
    final sign = switch (key[2]) {
      'b' => -1,
      '#' => 1,
      _ => 0,
    };
    final giro = giroFromText(
      '${fields['chords'] ?? ''}',
      minor: key[3]!.isNotEmpty,
    );
    if (!lengths.contains(giro.length)) {
      throw FormatException(
        '"chords" must have ${lengths.join(', ')} bars, not ${giro.length}.',
      );
    }
    final signature = named(
      'time_signature',
      TimeSignature.all,
      (s) => s.label,
      TimeSignature.fourFour,
    );
    final bpm = switch (fields['bpm']) {
      final num n when n.isFinite && n == n.roundToDouble() => n.toInt(),
      final String text => int.tryParse(text),
      _ => null,
    };
    final fastest = MetronomeController.maxBpmFor(signature);
    if (bpm == null || bpm < MetronomeController.minBpm || bpm > fastest) {
      throw FormatException(
        '"bpm" must be a whole number from ${MetronomeController.minBpm} to '
        '$fastest in ${signature.label}.',
      );
    }
    return Song(
      title: title,
      artist: tidyTitle('${fields['artist'] ?? ''}'),
      pitchClass: (_keys.indexOf(key[1]!) + sign) % 12,
      flat: sign < 0,
      giro: giro,
      bpm: bpm,
      signature: signature,
      style: named(
        'style',
        HarmonyStyle.values,
        (s) => s.name,
        HarmonyStyle.beat,
      ),
    );
  }

  /// How many bars a song may have.
  static const lengths = [4, 8, 12];

  /// The longest title, and artist: a title must read in the middle of the
  /// dial.
  static const titleLength = 40;

  /// [title] on one line, without spaces at its ends, cut at [titleLength].
  static String tidyTitle(String title) {
    final line = title.replaceAll(RegExp(r'[\s\x00-\x1F\x7F]+'), ' ').trim();
    return line.characters.take(titleLength).toString().trim();
  }

  final String title;

  /// Who made it known, as in the examples; empty when the player wrote none.
  final String artist;

  /// The title and, when there is one, the artist: "Ballad – Low End".
  String get signedTitle => artist.isEmpty ? title : '$title – $artist';

  /// The key, in semitones above C; minor when [giro] is.
  final int pitchClass;

  /// Whether a key on C♯/D♭ or F♯/G♭ is written with the flat, as the player
  /// who wrote the song did (HarmonyMusic.respellable); false for the others,
  /// which are written one way.
  final bool flat;
  final Giro giro;

  /// The tempo, counted in the beats of [signature].
  final int bpm;
  final TimeSignature signature;
  final HarmonyStyle style;

  /// The keys as [toFields] writes them.
  static const _keys = [
    ...['C', 'C#', 'D', 'Eb', 'E', 'F'],
    ...['F#', 'G', 'Ab', 'A', 'Bb', 'B'],
  ];

  /// The song in named fields: {title: Ballad, key: G, chords: "I | vi | IV
  /// V | I", bpm: 72, time_signature: 4/4, style: arpeggio}; the key of a
  /// minor one as "Gm"; the artist only when there is one. [forLink]: the chords with no sign a link would have
  /// to escape ("I-vi-IV.V-I").
  Map<String, Object> toFields({bool forLink = false}) => {
    'title': title,
    if (artist.isNotEmpty) 'artist': artist,
    'key': '${_keyName()}${giro.minor ? 'm' : ''}',
    'chords': forLink
        ? giroToText(giro, bar: '-', half: '.')
        : giroToText(giro),
    'bpm': bpm,
    'time_signature': signature.label,
    'style': style.name,
  };

  String _keyName() => switch (pitchClass) {
    1 when flat => 'Db',
    6 when flat => 'Gb',
    _ => _keys[pitchClass],
  };

  Song retitled(String title, {String? artist}) => Song(
    title: title,
    artist: artist ?? this.artist,
    pitchClass: pitchClass,
    flat: flat,
    giro: giro,
    bpm: bpm,
    signature: signature,
    style: style,
  );

  @override
  bool operator ==(Object other) =>
      other is Song &&
      other.title == title &&
      other.artist == artist &&
      other.pitchClass == pitchClass &&
      other.flat == flat &&
      other.giro == giro &&
      other.bpm == bpm &&
      other.signature == signature &&
      other.style == style;

  @override
  int get hashCode =>
      Object.hash(title, artist, pitchClass, flat, giro, bpm, signature, style);

  @override
  String toString() => '${toFields()}';
}
