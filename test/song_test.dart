// The songs the player writes, away from the screens: how they are written
// as text, kept on the phone, and sent in a link.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/pitch.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/giro_text.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/metronome/time_signature.dart';
import 'package:low_end/features/songs/song.dart';
import 'package:low_end/features/songs/song_book.dart';
import 'package:low_end/features/songs/song_chords.dart';
import 'package:low_end/features/songs/song_link.dart';
import 'package:low_end/l10n/app_localizations_en.dart';
import 'package:low_end/l10n/app_localizations_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _ballad = Song(
  title: 'Ballad',
  pitchClass: 7,
  giro: giroFromText('I | vi | IV V | I'),
  bpm: 72,
  style: HarmonyStyle.arpeggio,
);

/// The longest song there is, with the longest and strangest title.
final _longest = Song(
  title: "Don't stop (l'été) & 100% #1 – 'na vita!",
  pitchClass: 1,
  giro: Giro(
    List.filled(12, const GiroChord(6, 10, ChordQuality.halfDiminished)),
    secondHalves: List.filled(
      12,
      const GiroChord(3, 6, ChordQuality.dominantFlat9),
    ),
    minor: true,
  ),
  bpm: 350,
  signature: TimeSignature.sevenEight,
  style: HarmonyStyle.walking,
);

HarmonyMusic _music(Giro giro) => HarmonyMusic(
  pitchClass: 0,
  voicing: HarmonyVoicing.progression,
  giro: giro,
);

void main() {
  group('a giro in text', () {
    test('is what a musician would write', () {
      expect(giroToText(_ballad.giro), 'I | vi | IV V | I');
      expect(
        giroToText(Progression.minorTwoFiveOne.giro),
        'iim7b5 | V7b9 | i7 | i7',
      );
      expect(
        giroToText(Progression.andalusian.giro, bar: '-', half: '.'),
        'i-bVII-bVI-V',
      );
    });

    test('comes back the same: every progression, every chord proposed', () {
      for (final p in Progression.values) {
        final minor = p.giro.minor;
        for (final (bar, half) in [(' | ', ' '), ('-', '.')]) {
          final text = giroToText(p.giro, bar: bar, half: half);
          expect(giroFromText(text, minor: minor), p.giro, reason: text);
        }
      }
      for (final minor in [true, false]) {
        for (final family in ChordFamily.values) {
          for (final chord in songChords(minor: minor, family: family)) {
            for (final quality in ChordQuality.values) {
              final c = GiroChord(chord.degree, chord.offset, quality);
              expect(chordFromText(chordToText(c)), c, reason: chordToText(c));
            }
          }
        }
      }
    });

    test('reads the other ways to write a chord too', () {
      expect(giroFromText('| I | V |').length, 2);
      expect(chordFromText('♭VII'), chordFromText('bVII'));
      for (final (text, same) in [
        ('IIm7', 'ii7'),
        ('iiø', 'iim7b5'),
        ('ii7b5', 'iim7b5'),
        ('vii°', 'viidim'),
        ('IΔ7', 'Imaj7'),
        ('Vsus', 'Vsus4'),
        ('VIm', 'vi'),
      ]) {
        expect(chordFromText(text), chordFromText(same), reason: text);
      }
    });

    test('says what it cannot read', () {
      for (final text in ['', 'H', 'I | | V', 'I IV V', 'I | Vxx', 'Iv']) {
        expect(
          () => giroFromText(text),
          throwsFormatException,
          reason: '"$text"',
        );
      }
    });
  });

  group('a song', () {
    test('is read from named fields, with the usual bar and style', () {
      final song = Song.fromFields(const {
        'title': '  A  \n song ',
        'key': 'Bbm',
        'chords': 'i | iv | V7 | i',
        'bpm': '90',
      });
      expect(song.title, 'A song');
      expect(song.pitchClass, 10);
      expect(song.giro.minor, isTrue);
      expect(song.bpm, 90);
      expect(song.signature, TimeSignature.fourFour);
      expect(song.style, HarmonyStyle.beat);
      for (final (key, pitchClass) in [('Cb', 11), ('B#', 0), ('F♯m', 6)]) {
        expect(
          Song.fromFields({...song.toFields(), 'key': key}).pitchClass,
          pitchClass,
        );
      }
    });

    test('comes back the same from its fields and from its link', () {
      for (final song in [_ballad, _longest]) {
        expect(Song.fromFields(song.toFields()), song);
        final json = jsonDecode(jsonEncode(song.toFields())) as Map;
        expect(Song.fromFields(json), song);
        expect(songFromMessage(songLink(song)), song);
      }
    });

    test('has an artist, if the player wrote one, wherever it goes', () {
      final signed = Song.fromFields({
        ..._ballad.toFields(),
        'artist': ' Ben  E. King ',
      });
      expect(signed.artist, 'Ben E. King');
      expect(signed, isNot(_ballad));
      expect(Song.fromFields(signed.toFields()), signed);
      expect(songFromMessage(songLink(signed)), signed);
      expect(signed.retitled('Other').artist, 'Ben E. King');
      expect(
        songMessage(signed, AppLocalizationsEn(), NoteNames.letters),
        startsWith('Ballad – Ben E. King\n'),
      );
      // The songs of before have none, and are written as they were.
      expect(_ballad.artist, '');
      expect(_ballad.toFields().keys, isNot(contains('artist')));
    });

    test('keeps a key written with a flat, C♯ and F♯ only', () {
      for (final (key, note, flat) in [
        ('Db', 1, true),
        ('C#', 1, false),
        ('Gbm', 6, true),
        ('F#m', 6, false),
        ('Bb', 10, false),
      ]) {
        final song = Song.fromFields({..._ballad.toFields(), 'key': key});
        expect((song.pitchClass, song.flat), (note, flat), reason: key);
        expect(song.toFields()['key'], key);
        expect(songFromMessage(songLink(song)), song);
      }
    });

    test('reads a link sent on WhatsApp, alone or in its message', () {
      const link =
          'https://luigir86.github.io/low-end/song.html#title=Fly%20Me%20to%20'
          'the%20Moon%202&artist=Frank%20Sinatra&key=Cm&chords=i7-iv7-bVII7-'
          'bIIImaj7-bVImaj7-iim7b5-V7b9-i7&bpm=110&time_signature=4/4'
          '&style=walking';
      for (final message in [link, 'Fly Me to the Moon 2\n\n$link']) {
        final song = songFromMessage(message)!;
        expect(song.title, 'Fly Me to the Moon 2');
        expect(song.artist, 'Frank Sinatra');
        expect(song.giro.length, 8);
        expect(song.bpm, 110);
      }
    });

    test('says which field is missing or wrong', () {
      final good = _ballad.toFields();
      for (final (field, wrong) in [
        ('title', ' '),
        ('key', 'H'),
        ('key', null),
        ('chords', 'I | V'),
        ('chords', 'I | V | x | I'),
        ('bpm', 20),
        ('bpm', 300),
        ('bpm', 72.5),
        ('bpm', null),
        ('time_signature', '4/5'),
        ('style', 'tone'),
      ]) {
        expect(
          () => Song.fromFields({...good, field: wrong}),
          throwsFormatException,
          reason: '$field $wrong',
        );
      }
      // Faster than 250 only in the bars counted in eighths.
      final fast = {...good, 'bpm': 300, 'time_signature': '7/8'};
      expect(Song.fromFields(fast).bpm, 300);
    });
  });

  group('a song sent', () {
    test('is a message with its chords and a link', () {
      expect(
        songMessage(_ballad, AppLocalizationsIt(), NoteNames.solfege),
        'Ballad\n'
        'Sol | Mi− | Do Re | Sol\n'
        '4/4 · 72 BPM · Arpeggio\n'
        '\n'
        'https://luigir86.github.io/low-end/song.html#title=Ballad&key=G'
        '&chords=I-vi-IV.V-I&bpm=72&time_signature=4/4&style=arpeggio',
      );
      final long = songMessage(
        _longest,
        AppLocalizationsEn(),
        NoteNames.letters,
      );
      expect(long.split('\n').length, 7, reason: '12 bars on three lines');
    });

    test('is summed up in a line, never with all its chords', () {
      String line(Song song) =>
          songSummary(AppLocalizationsEn(), song, NoteNames.letters);
      expect(line(_ballad), '4 bars · G major');
      expect(line(_longest), startsWith('12 bars · '));
      final blues = Song(
        title: 'Mine',
        pitchClass: 6,
        flat: true,
        giro: Progression.blues.giro,
        bpm: 90,
      );
      expect(line(blues), 'Blues · G♭ major');
    });

    test('has a link that no chat cuts', () {
      final link = songLink(_longest);
      expect(link, matches(RegExp(r'^https://[\w./#=&%-]+\w$')));
      expect(link.length, lessThan(450));
    });

    test('is found in the message, whatever is around it', () {
      final message = songMessage(
        _ballad,
        AppLocalizationsEn(),
        NoteNames.letters,
      );
      expect(songFromMessage('Luca: look!\n$message\nBye'), _ballad);
      expect(songFromMessage('<${songLink(_ballad)}>.'), _ballad);
      expect(songFromMessage('nothing here'), isNull);
      expect(
        songFromMessage('https://luigir86.github.io/low-end/'),
        isNull,
        reason: 'the app shared, not a song',
      );
      for (final cut in ['title=X&key=G', 'title=%E0%A4&key=G', 'title=%2']) {
        expect(
          () => songFromMessage('lowend://song?$cut'),
          throwsFormatException,
          reason: cut,
        );
      }
    });

    test('opens the app with a link of its own', () {
      final query = songLink(_ballad).split('#').last;
      expect(songFromUri(Uri.parse('lowend://song?$query')), _ballad);
      // The web app's address, after its "#".
      expect(songFromUri(Uri.parse('/song?$query')), _ballad);
      expect(songFromUri(Uri.parse('lowend://action/get_state')), isNull);
      expect(songFromUri(Uri.parse('/action/get_state')), isNull);
      expect(
        () => songFromUri(Uri.parse('lowend://song')),
        throwsFormatException,
      );
    });
  });

  group("the player's songs", () {
    Future<AppSettings> open([Map<String, Object> kept = const {}]) {
      SharedPreferences.setMockInitialValues(kept);
      return AppSettings.load();
    }

    test('are kept for the next launch, the newest first', () async {
      final first = await open();
      first.songs
        ..save(_ballad)
        ..save(_longest)
        ..load('Ballad', own: true);
      await Future<void>.delayed(Duration.zero);
      final songs = (await AppSettings.load()).songs;
      expect(songs.songs, [_longest, _ballad]);
      expect(songs.playing(_music(_ballad.giro)), (title: 'Ballad', own: true));
      expect(songs.ownPlaying(_music(_ballad.giro)), _ballad);
    });

    test('one that cannot be read is neither shown nor lost', () async {
      const later = '{"title":"Later","chords":"I|I|I|I|I|I|I|I|I|I|I|I|I"}';
      final settings = await open({
        'songs': [later, jsonEncode(_ballad.toFields()), 'not json', '[]'],
      });
      expect(settings.songs.songs, [_ballad]);
      settings.songs.delete('Ballad');
      await Future<void>.delayed(Duration.zero);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('songs'), [later, 'not json', '[]']);
    });

    test('have titles all different, from the examples too', () async {
      final songs = (await open()).songs;
      expect(songs.freeTitle('Blue Bossa'), 'Blue Bossa 2');
      expect(songs.save(_ballad.retitled('Blue Bossa')).title, 'Blue Bossa 2');
      expect(songs.freeTitle('Blue Bossa 2'), 'Blue Bossa 3');
      expect(songs.freeTitle('Blue Bossa 2', but: 'Blue Bossa 2'), isNot('3'));
      // The number fits in the longest title.
      final long = 'x' * Song.titleLength;
      songs.save(_ballad.retitled(long));
      expect(songs.freeTitle(long), '${'x' * (Song.titleLength - 2)} 2');
    });

    test('are told apart by their letters, not by their capitals', () async {
      final book = SongBook();
      book.save(_ballad.retitled('Ballad'));
      expect(book.save(_ballad.retitled('ballad')).title, 'ballad 2');
      expect(book.save(_ballad.retitled('stand by me')).title, 'stand by me 2');
      expect(book.named('BALLAD')?.title, 'Ballad');
      // The song itself may change its capitals.
      expect(
        book.save(_ballad.retitled('BALLAD'), replacing: 'Ballad').title,
        'BALLAD',
      );
      expect(book.songs, hasLength(3));
    });

    test('a number of the title itself is no copy', () {
      final book = SongBook()..save(_ballad.retitled('Route 66'));
      expect(book.freeTitle('Route 66'), 'Route 66 2');
      book.save(_ballad.retitled('Route 66'));
      expect(book.freeTitle('Route 66 2'), 'Route 66 3');
    });

    test('one saved again stays in its place', () async {
      final songs = (await open()).songs
        ..save(_ballad)
        ..save(_longest)
        ..load('Ballad', own: true);
      songs.save(_ballad.retitled('Slow ballad'), replacing: 'Ballad');
      expect(songs.songs.map((s) => s.title), [_longest.title, 'Slow ballad']);
      // It is still the one on screen, under its new name.
      expect(songs.playing(_music(_ballad.giro))!.title, 'Slow ballad');
    });

    test('the song on screen is so as long as it has its chords', () async {
      final songs = (await open()).songs..load('Blue Bossa', own: false);
      final music = _music(Progression.minorTwoFiveOne.giro);
      expect(songs.playing(music), (title: 'Blue Bossa', own: false));
      expect(songs.ownPlaying(music), isNull);
      expect(songs.playing(music.copyWith(pitchClass: 5)), isNotNull);
      expect(songs.playing(_music(Progression.blues.giro)), isNull);
      expect(
        songs.playing(music.copyWith(voicing: HarmonyVoicing.chord)),
        isNull,
      );
      songs.leave();
      expect(songs.playing(music), isNull);
    });
  });

  group('two tabs of the web app', () {
    late SharedPreferences prefs;
    late SongBook book;

    /// What another tab writes, past this one's back.
    void elsewhere(List<Song> songs) => SharedPreferences.setMockInitialValues({
      'songs': [for (final song in songs) jsonEncode(song.toFields())],
    });
    Future<List<String>> kept() async {
      await pumpEventQueue();
      await prefs.reload();
      return [
        for (final text in prefs.getStringList('songs') ?? const <String>[])
          (jsonDecode(text) as Map)['title'] as String,
      ];
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      book = SongBook(prefs, true);
    });

    test('a song saved in one is not lost when the other saves', () async {
      elsewhere([_longest]);
      expect(book.save(_ballad), _ballad);
      // Seen at once here, the other's as soon as it is read.
      expect(book.songs, [_ballad]);
      expect(await kept(), ['Ballad', _longest.title]);
      expect(book.songs, [_ballad, _longest]);
    });

    test('a title taken by the other tab gets a number', () async {
      elsewhere([_longest.retitled('Ballad')]);
      book
        ..save(_ballad)
        ..load('Ballad', own: true);
      expect(await kept(), ['Ballad 2', 'Ballad']);
      // The song on screen is still this one.
      expect(book.playing(_music(_ballad.giro))!.title, 'Ballad 2');
    });

    test('changes one after the other are all kept', () async {
      elsewhere([_longest]);
      book
        ..save(_ballad)
        ..save(_ballad.retitled('Slow'), replacing: 'Ballad')
        ..save(_ballad.retitled('Third'))
        ..delete('Slow');
      expect(await kept(), ['Third', _longest.title]);
    });

    test('a song deleted here goes from the store, the rest stays', () async {
      book.save(_ballad);
      await pumpEventQueue();
      elsewhere([_longest, _ballad]);
      book.delete('Ballad');
      expect(await kept(), [_longest.title]);
    });

    test('coming back to a tab shows what the other did', () async {
      var told = 0;
      book.addListener(() => told++);
      await book.refresh();
      expect(told, 0);
      elsewhere([_longest]);
      await book.refresh();
      expect(book.songs, [_longest]);
      expect(told, 1);
    });
  });

  test('all the songs go in one message, and come back from it', () {
    final songs = [_ballad, _longest];
    final message = songsMessage(songs);
    expect(songsFromMessage('Hello\n$message\nciao'), songs);
    // One cut by a chat is left out, not the others.
    expect(songsFromMessage('lowend://song?title=X\n$message'), songs);
    expect(songsFromMessage('Hello'), isEmpty);
    final book = SongBook()..save(_longest);
    expect(book.addAll(songs), 1);
    expect(book.songs, [_ballad, _longest]);
    expect(book.addAll(songs), 0);
    final empty = SongBook();
    expect(empty.addAll(songs), 2);
    expect(empty.songs, songs);
  });

  test('Harmony opens again on chords of the player\'s own', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await AppSettings.load();
    final giro = giroFromText('i | bVI IV7 | V7b9 | i', minor: true);
    final harmony = HarmonyController(SilentToneOutput())..setGiro(giro);
    settings.rememberHarmony(harmony.setup);
    await Future<void>.delayed(Duration.zero);
    final kept = (await AppSettings.load()).harmony!;
    expect(kept.giro, giro);
    // Chords no version ever wrote: the first progression, as before.
    SharedPreferences.setMockInitialValues({
      'harmony': '{"key":2,"chords":"?","style":"beat"}',
    });
    final other = (await AppSettings.load()).harmony!;
    expect(other.giro, Progression.values.first.giro);
    expect(other.pitchClass, 2);
    harmony.dispose();
  });

  test('the chords proposed follow those of the song', () {
    ChordFamily of(Progression p) => ChordFamily.of(p.giro);
    expect(of(Progression.oneSixFourFive), ChordFamily.triads);
    expect(of(Progression.blues), ChordFamily.blues);
    expect(of(Progression.twoFiveOne), ChordFamily.sevenths);
    for (final minor in [true, false]) {
      for (final family in ChordFamily.values) {
        final chords = songChords(minor: minor, family: family);
        expect(
          {for (final c in chords) c.offset},
          {for (var i = 0; i < 12; i++) i},
          reason: 'one on each note',
        );
      }
    }
    expect(
      [
        for (final c in songChords(minor: true, family: ChordFamily.triads))
          c.numeral,
      ].take(6),
      ['i', '♭III', 'iv', 'V', '♭VI', '♭VII'],
    );
  });
}
