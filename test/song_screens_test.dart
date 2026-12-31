// The songs on screen: the list in two pages, the page where one is written,
// a song that arrives, and what Harmony and the actions make of them.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/loop_transport.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/giro_text.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/metronome/time_signature.dart';
import 'package:low_end/features/songs/song.dart';
import 'package:low_end/features/songs/song_bars.dart';
import 'package:low_end/features/songs/song_draft.dart';
import 'package:low_end/features/songs/song_editor.dart';
import 'package:low_end/features/songs/song_link.dart';
import 'package:low_end/features/songs/song_pictures.dart';
import 'package:low_end/features/songs/song_qr.dart';
import 'package:low_end/features/songs/song_share_page.dart';
import 'package:low_end/widgets/dial.dart';
import 'package:low_end/widgets/twelve_keys.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'material_ui_finders.dart';

final _ballad = Song(
  title: 'Ballad',
  pitchClass: 7,
  giro: giroFromText('I | V | vi | IV'),
  bpm: 72,
  style: HarmonyStyle.held,
);

const _edit = Key('editSongButton');

/// Chooses how many bars the song has.
Future<void> _setLength(WidgetTester tester, int bars) async {
  await _tapKey(tester, const Key('songLength'));
  await _tap(tester, find.text('$bars').last);
}

const _songs = Key('songsButton');
const _save = Key('songSave');
const _listen = Key('songListen');
const _yes = Key('songYes');

/// A piano whose sounds cannot be read.
class _BrokenPiano extends SilentPianoOutput {
  @override
  Future<LoopStart> play({
    required List<PianoChord> chords,
    required PianoStyle style,
    required int bpm,
    required TimeSignature signature,
    required double a4,
    required double volume,
    int phase = 0,
    List<PianoChord?> secondHalves = const [],
    bool fromTheTop = false,
    bool onTheBeat = false,
    bool patient = false,
    bool handOver = false,
    int Function(int bars)? landsOn,
  }) async => throw StateError('no sound');
}

/// The app open on Harmony, in a progression; the scope of its controllers.
Future<AudioScope> _open(
  WidgetTester tester, {
  List<Song> songs = const [],
  Song? playing,
  Size size = const Size(411, 914),
  SilentPianoOutput? piano,
  SongPictures? pictures,
}) async {
  SharedPreferences.setMockInitialValues({
    'seen_guide': true,
    'seen_swipe_hint': true,
    'section': 'harmony',
    'note_names': 'letters',
  });
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final settings = await AppSettings.load();
  songs.reversed.forEach(settings.songs.save);
  await tester.pumpWidget(
    LowEndApp(
      toneOutput: SilentToneOutput(),
      pianoOutput: piano ?? SilentPianoOutput(),
      micInput: FakeMicInput(),
      settings: settings,
      songPictures: pictures,
    ),
  );
  await tester.pumpAndSettle();
  final scope = _scope(tester);
  scope.harmony.setVoicing(HarmonyVoicing.progression);
  if (playing != null) {
    await scope.actions.call('harmony_set', {'song': playing.title});
  }
  await tester.pumpAndSettle();
  return scope;
}

AudioScope _scope(WidgetTester tester) =>
    AudioScope.of(tester.element(find.byType(HomeShell, skipOffstage: false)));

Future<void> _tap(WidgetTester tester, Finder what) async {
  await tester.ensureVisible(what);
  await tester.pumpAndSettle();
  await tester.tap(what);
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, Key key) =>
    _tap(tester, find.byKey(key));

/// The chord proposed at [index] in the panel, or the note in the key sheet.
Future<void> _choose(WidgetTester tester, int index) =>
    _tapKey(tester, TwelveKeys.at(index));

/// Nothing here waits for the sound: a fixed time instead of settling.
Future<void> _stop(WidgetTester tester, AudioScope scope) async {
  unawaited(scope.harmony.stop());
  unawaited(scope.metronome.stop());
  await tester.pump(const Duration(seconds: 3));
}

String _name(WidgetTester tester) => tester
    .widget<TextField>(find.byKey(const Key('songName')))
    .controller!
    .text;

/// The [title] of a song in the middle of the dial.
Finder _inDial(String title) => find.descendant(
  of: find.byKey(DialLayout.dialKey),
  matching: find.text(title),
);

/// What the phone's clipboard holds.
void _copy(WidgetTester tester, String? text) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => switch (call.method) {
      'Clipboard.getData' => text == null ? null : {'text': text},
      _ => null,
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}

void main() {
  testWidgets('an example is changed as a copy of it, and saved among the '
      "player's own", (tester) async {
    final scope = await _open(tester);
    await _tapKey(tester, _songs);
    await _tapKey(tester, const ValueKey('song-Stand by Me'));
    // The middle of the dial says the song and its key.
    expect(_inDial('Stand by Me'), findsOneWidget);
    expect(_inDial('A\u00A0major'), findsOneWidget);
    expect(find.tooltip('New song from this one'), findsOneWidget);
    await _tapKey(tester, _edit);
    expect(_name(tester), 'Stand by Me 2');
    expect(find.textContaining('Copy of Stand by Me'), findsOneWidget);
    await _tapKey(tester, SongBars.chordKey(1));
    expect(find.text('Bar 2'), findsOneWidget);
    await _choose(tester, 2); // iii, C♯ minor
    await _tapKey(tester, _save);
    expect(find.byType(SongEditorPage), findsNothing);
    expect(_inDial('Stand by Me 2'), findsOneWidget);
    expect(find.text('“Stand by Me 2” saved to your songs'), findsOneWidget);
    expect(find.tooltip('Edit song'), findsOneWidget);
    final saved = scope.songs.songs.single;
    expect(saved.title, 'Stand by Me 2');
    expect(giroToText(saved.giro), 'I | iii | IV | V7');
    // In the list it is on the player's own page, which opens first.
    await _tapKey(tester, _songs);
    expect(find.byKey(const ValueKey('own-Stand by Me 2')), findsOneWidget);
    expect(find.text('4 bars · A major'), findsOneWidget);
  });

  testWidgets('a new song asks its key first, then the chords', (tester) async {
    final scope = await _open(tester);
    final before = scope.harmony.setup;
    await _tapKey(tester, _songs);
    await _tap(tester, find.text('My songs'));
    expect(find.textContaining('The songs you save are here'), findsOneWidget);
    await _tapKey(tester, const Key('newSong'));
    expect(find.text('What key is it in?'), findsOneWidget);
    await _tap(tester, find.text('Minor'));
    await _choose(tester, 0); // C
    expect(find.text('Bar 1'), findsOneWidget);
    expect(scope.harmony.music.giro.toString(), 'i–i–i–i (minor)');
    expect(scope.harmony.music.pitchClass, 0);
    // Nothing written yet, nothing to lose: it closes without a question,
    // the chords first, and Harmony is as it was.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Bar 1'), findsNothing);
    await _tap(tester, find.byType(CloseButton));
    expect(find.byType(SongEditorPage), findsNothing);
    expect(scope.harmony.setup.giro, before.giro);
    expect(scope.harmony.music.pitchClass, before.pitchClass);
    expect(scope.songs.songs, isEmpty);
    expect(scope.songs.editing, isFalse);
  });

  testWidgets("one of the player's own is changed in place; closing asks, and "
      'gives Harmony back', (tester) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    expect(find.text('Edit song'), findsOneWidget);
    await _tapKey(tester, SongBars.chordKey(0));
    await _choose(tester, 5); // vi
    await _tapKey(tester, const Key('songBarDone'));
    expect(giroToText(scope.harmony.music.giro), 'vi | V | vi | IV');
    await _tap(tester, find.byType(CloseButton));
    expect(find.text('Leave without saving?'), findsOneWidget);
    await _tap(tester, find.text('Keep editing'));
    expect(find.byType(SongEditorPage), findsOneWidget);
    await _tap(tester, find.byType(CloseButton));
    await _tapKey(tester, _yes);
    expect(scope.harmony.music.giro, _ballad.giro);
    expect(scope.songs.songs, [_ballad]);
    expect(_inDial('Ballad'), findsOneWidget);
    // The name alone is worth the question too.
    await _tapKey(tester, _edit);
    await tester.enterText(find.byKey(const Key('songName')), 'Lullaby');
    await _tap(tester, find.byType(CloseButton));
    await _tap(tester, find.text('Keep editing'));
    await _tapKey(tester, _save);
    expect(scope.songs.songs, [_ballad.retitled('Lullaby')]);
    expect(_inDial('Lullaby'), findsOneWidget);
  });

  testWidgets('closing gives back a chord held by the tone, and stops what '
      'the page started', (tester) async {
    final scope = await _open(tester);
    scope.harmony
      ..setChord(ChordQuality.minor7)
      ..setVoicing(HarmonyVoicing.chord)
      ..setContinuous(true);
    await tester.pumpAndSettle();
    final before = scope.harmony.setup;
    // Sent by a link: the page opens from Chord mode too.
    await tester.binding.handlePushRoute(
      '/song?${songLink(_ballad).split('#').last}',
    );
    await tester.pumpAndSettle();
    expect(find.text('Song received'), findsOneWidget);
    expect(scope.harmony.music.showsKey, isTrue);
    expect(scope.harmony.continuous, isFalse);
    await tester.tap(find.byKey(_listen));
    await tester.pump(const Duration(seconds: 1));
    expect(scope.harmony.isPlaying, isTrue);
    expect(find.text('Stop'), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pump(const Duration(seconds: 1));
    expect(scope.harmony.isPlaying, isFalse);
    final after = scope.harmony.setup;
    expect(after.voicing, before.voicing);
    expect(after.chordVoicing, before.chordVoicing);
    expect(after.chord, before.chord);
    expect(after.giro, before.giro);
    expect(after.pitchClass, before.pitchClass);
    expect(after.style, before.style);
    expect(after.continuous, isTrue);
    expect(scope.metronome.bpm, isNot(72));
    expect(scope.songs.songs, isEmpty);
    await _stop(tester, scope);
  });

  for (final metronome in [false, true]) {
    testWidgets('closing while it plays goes back to what played before'
        '${metronome ? ', the metronome too' : ''}', (tester) async {
      final scope = await _open(tester);
      scope.harmony
        ..setProgression(Progression.blues)
        ..setPitchClass(2);
      if (metronome) unawaited(scope.metronome.start());
      unawaited(scope.harmony.start());
      await tester.pump(const Duration(seconds: 5));
      final bpm = scope.metronome.bpm;
      await tester.binding.handlePushRoute(
        '/song?${songLink(_ballad).split('#').last}',
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 1));
      expect(scope.harmony.music.giro, _ballad.giro);
      await tester.tap(find.byType(CloseButton));
      // The page leaves while the loop it goes back to gets ready.
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(SongEditorPage), findsNothing);
      expect(scope.harmony.isPlaying, isTrue);
      expect(scope.harmony.music.giro, Progression.blues.giro);
      expect(scope.harmony.music.pitchClass, 2);
      expect(scope.metronome.bpm, bpm);
      await _stop(tester, scope);
    });
  }

  testWidgets('a tempo too fast for the bar put back slows down with it', (
    tester,
  ) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    scope.metronome.setSignature(TimeSignature.sevenEight);
    await tester.pumpAndSettle();
    await _tapKey(tester, _edit);
    scope.metronome.setBpm(390);
    await tester.pumpAndSettle();
    await _tapKey(tester, const Key('songTempo'));
    await tester.enterText(find.byType(TextField).last, '390');
    await _tap(tester, find.text('OK'));
    expect(scope.metronome.bpm, 390);
    await _tapKey(tester, const Key('songPutBack'));
    await _tapKey(tester, _save);
    final saved = scope.songs.songs.single;
    expect(saved.signature, TimeSignature.fourFour);
    expect(saved.bpm, scope.metronome.bpm);
    expect(Song.fromFields(saved.toFields()), saved);
  });

  testWidgets('a song whose link opened the app is on its page', (
    tester,
  ) async {
    // As MainActivity passes it: the link whole (OpenLinks.ownLink).
    tester.platformDispatcher.defaultRouteNameTestValue = 'lowend://song?title=Rock%20%26%20Roll&key=F%23m&chords=i-bVI-iv-V7&bpm=90';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    SharedPreferences.setMockInitialValues({'note_names': 'letters'});
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        pianoOutput: SilentPianoOutput(),
        micInput: FakeMicInput(),
        settings: await AppSettings.load(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('What would you like to do?'), findsNothing);
    expect(find.text('Song received'), findsOneWidget);
    expect(
      find.text('It stays among your songs only if you save it'),
      findsOneWidget,
    );
    expect(_name(tester), 'Rock & Roll');
    expect(find.text('F♯ minor'), findsOneWidget);
    // The hint about the swipe, sideways, waits: the page covers the dial.
    expect(find.byKey(const Key('notice')), findsNothing);
  });

  testWidgets('the style is beside the tempo, the pencil at the end of the '
      'last row, in both modes', (tester) async {
    final scope = await _open(tester);
    Offset at(Key key) => tester.getCenter(find.byKey(key));
    final style = at(const Key('styleButton'));
    expect(style.dy, at(const Key('harmonyTempo')).dy);
    expect(style.dx, greaterThan(at(const Key('harmonyTempo')).dx));
    expect(at(_edit).dy, at(const Key('progressionMenu')).dy);
    expect(at(_edit).dx, style.dx);
    scope.harmony.setVoicing(HarmonyVoicing.root);
    await tester.pumpAndSettle();
    expect(at(const Key('styleButton')), style);
    expect(find.byKey(_edit), findsNothing);
  });

  testWidgets('key, bars and meter, then style and tempo, over the edges of '
      'the bars', (tester) async {
    await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final scale in [1.0, 1.5]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpAndSettle();
      Rect at(Key key) => tester.getRect(find.byKey(key));
      final [key, bars, meter, style, tempo] = [
        for (final name in [
          'songKey',
          'songLength',
          'songSignature',
          'songStyle',
          'songTempo',
        ])
          at(Key(name)),
      ];
      expect({key.top, bars.top, meter.top}, hasLength(1));
      expect({style.top, tempo.top}, hasLength(1));
      expect(style.top, greaterThan(key.bottom));
      expect({
        for (final f in [key, bars, meter, style, tempo]) f.height,
      }, hasLength(1));
      expect(bars.left, moreOrLessEquals(at(SongBars.chordKey(2)).left));
      expect(meter.left, moreOrLessEquals(at(SongBars.chordKey(3)).left));
      expect(tempo.left, moreOrLessEquals(meter.left));
      expect(tempo.right, moreOrLessEquals(meter.right));
    }
  });

  testWidgets('each line of bars has the number of its first one, unless '
      'there is only one line', (tester) async {
    await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    List<int> numbers() => [
      for (var bar = 0; bar < 12; bar++)
        if (find.byKey(SongBars.numberKey(bar)).evaluate().isNotEmpty) bar + 1,
    ];
    final draft = tester.widget<SongBars>(find.byType(SongBars)).draft;
    draft.setLength(4);
    await tester.pumpAndSettle();
    expect(numbers(), isEmpty);
    draft.setLength(12);
    await tester.pumpAndSettle();
    expect(numbers(), [1, 5, 9]);
    // Beside the bars, not over them.
    expect(
      tester.getRect(find.byKey(SongBars.numberKey(4))).right,
      lessThanOrEqualTo(tester.getRect(find.byKey(SongBars.chordKey(4))).left),
    );
    await _tapKey(tester, SongBars.chordKey(0));
    await _tapKey(tester, const Key('songTwoChords'));
    expect(numbers(), [1, 3, 5, 7, 9, 11]);
  });

  testWidgets('the page says what the song is before its bars, upright and '
      'sideways', (tester) async {
    await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    Offset at(Key key) => tester.getCenter(find.byKey(key));
    const order = [Key('songName'), Key('songKey'), Key('songStyle')];
    var above = 0.0;
    for (final key in [...order, SongBars.chordKey(0)]) {
      expect(at(key).dy, greaterThan(above));
      above = at(key).dy;
    }
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpAndSettle();
    for (final key in order) {
      expect(at(key).dx, lessThan(400));
    }
    expect(at(SongBars.chordKey(0)).dx, greaterThan(400));
    // The chords take the place of what the song is: the bars stay still.
    final bar = at(SongBars.chordKey(0));
    await _tapKey(tester, SongBars.chordKey(0));
    expect(at(SongBars.chordKey(0)), bar);
    expect(at(TwelveKeys.at(0)).dx, lessThan(400));
  });

  testWidgets('a long title is cut, and leaves the chord its size', (
    tester,
  ) async {
    Future<double> chordSize(String title) async {
      final song = _ballad.retitled(title);
      final scope = await _open(
        tester,
        songs: [song],
        playing: song,
        size: const Size(360, 640),
      );
      unawaited(scope.harmony.start());
      await tester.pump(const Duration(seconds: 2));
      final size = tester.getSize(_inDial('G').first);
      final box = tester.renderObject<RenderBox>(_inDial('G').first);
      final scale =
          box.localToGlobal(Offset(size.width, 0)).dx -
          box.localToGlobal(Offset.zero).dx;
      await _stop(tester, scope);
      await tester.pumpWidget(const SizedBox());
      return scale / size.width;
    }

    final short = await chordSize('Ballad');
    final long = await chordSize('A very long title that never seems to end');
    expect(long, closeTo(short, 0.01));
  });

  testWidgets('from major to minor the chords written stay, and it is said', (
    tester,
  ) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    await _tapKey(tester, const Key('songKey'));
    const said = 'The chords you chose stay the same';
    expect(find.text(said), findsNothing);
    await _tap(tester, find.text('Minor'));
    expect(find.text(said), findsOneWidget);
    expect(scope.harmony.music.giro.bars, _ballad.giro.bars);
  });

  testWidgets('a new song lengthened before any chord is chosen turns minor '
      'whole', (tester) async {
    final scope = await _open(tester);
    await _tapKey(tester, _songs);
    await _tap(tester, find.text('My songs'));
    await _tapKey(tester, const Key('newSong'));
    await _choose(tester, 0);
    await _setLength(tester, 12);
    await _tapKey(tester, const Key('songKey'));
    await _tap(tester, find.text('Minor'));
    expect(find.text('The chords you chose stay the same'), findsNothing);
    expect(scope.harmony.music.giro, SongDraft.blank(minor: true, length: 12));
  });

  testWidgets('the key is written with the sharp or the flat, as chosen', (
    tester,
  ) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    await _tapKey(tester, const Key('songKey'));
    expect(find.byKey(const Key('songKeyFlat-true')), findsNothing);
    // F♯ has two ways: the sheet stays to ask which.
    await _choose(tester, 6);
    expect(find.text('F♯\u00A0major'.replaceAll('\u00A0', ' ')), findsWidgets);
    await _tapKey(tester, const Key('songKeyFlat-true'));
    expect(find.byKey(const Key('songKeyFlat-true')), findsNothing);
    expect(find.text('G♭ major'), findsOneWidget);
    expect(scope.harmony.music.spelledFlat(6), isTrue);
    await _tapKey(tester, _save);
    expect(scope.songs.named('Ballad')!.toFields()['key'], 'Gb');
    // Written the other way for something else, the song brings its own.
    scope.harmony.toggleSpelling(6);
    await scope.actions.call('harmony_set', {'song': 'Ballad'});
    expect(scope.harmony.music.spelledFlat(6), isTrue);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('closing gives back how the notes were written', (tester) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    await _tapKey(tester, const Key('songKey'));
    await _choose(tester, 6);
    await _tapKey(tester, const Key('songKeyFlat-true'));
    await _tap(tester, find.byType(CloseButton));
    await _tapKey(tester, _yes);
    expect(scope.harmony.music.flats, isEmpty);
    expect(scope.harmony.music.pitchClass, 7);
  });

  testWidgets('"Listen" starts from the bar being written, or from the top', (
    tester,
  ) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    await _tapKey(tester, SongBars.chordKey(2));
    await tester.tap(find.byKey(_listen));
    await tester.pump();
    expect(scope.harmony.isPlaying, isTrue);
    expect(scope.harmony.step, 2);
    await tester.tap(find.byKey(_listen));
    await _stop(tester, scope);
    await _tapKey(tester, const Key('songBarDone'));
    await tester.tap(find.byKey(_listen));
    await tester.pump();
    expect(scope.harmony.step, 0);
    await tester.tap(find.byKey(_listen));
    await _stop(tester, scope);
    // Saved with a bar still chosen, Harmony is back at the first.
    await _tapKey(tester, SongBars.chordKey(3));
    await tester.tap(find.byKey(_listen));
    await _stop(tester, scope);
    await _tapKey(tester, _save);
    expect(scope.harmony.music.startBar, 0);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('a chord the song already has comes back as it is there', (
    tester,
  ) async {
    final scope = await _open(
      tester,
      songs: [_ballad.retitled('Sixth')],
      playing: _ballad.retitled('Sixth'),
    );
    await _tapKey(tester, _edit);
    // The fifth becomes a seventh, and is then proposed so in another bar.
    await _tapKey(tester, SongBars.chordKey(1));
    await _tapKey(tester, const Key('songChordType'));
    await _tap(tester, find.text('Dominant 7th (7)').last);
    await _tapKey(tester, SongBars.chordKey(3));
    await _choose(tester, 4);
    expect(scope.harmony.music.giro.bars[3].quality, ChordQuality.dominant);
  });

  testWidgets('the page says that the sound could not start', (tester) async {
    final scope = await _open(
      tester,
      songs: [_ballad],
      playing: _ballad,
      piano: _BrokenPiano(),
    );
    await _tapKey(tester, _edit);
    expect(find.byKey(const Key('songSound')), findsNothing);
    await tester.tap(find.byKey(_listen));
    await tester.pump(const Duration(seconds: 1));
    expect(scope.harmony.audioFailed, isTrue);
    expect(find.text('Sound could not start on this device.'), findsWidgets);
    expect(find.byKey(const Key('songSound')), findsOneWidget);
    await _stop(tester, scope);
  });

  testWidgets('the song on screen has a tick in its list', (tester) async {
    final other = _ballad.retitled('Other');
    await _open(tester, songs: [other, _ballad], playing: _ballad);
    await _tapKey(tester, _songs);
    Finder tick(String key) => find.descendant(
      of: find.byKey(ValueKey(key)),
      matching: find.byIcon(Icons.check),
    );
    expect(tick('own-Ballad'), findsOneWidget);
    expect(tick('own-Other'), findsNothing);
  });

  testWidgets("the list's menu edits, copies and deletes a song without "
      'choosing it first', (tester) async {
    final other = _ballad.retitled('Other');
    final scope = await _open(tester, songs: [other, _ballad], playing: other);
    Future<void> menu(String title, Key item) async {
      await _tapKey(tester, _songs);
      await _tapKey(tester, ValueKey('ownMore-$title'));
      await _tapKey(tester, item);
    }

    // Duplicate: the copy is on top, the list stays open and says it.
    await menu('Ballad', const Key('ownDuplicate'));
    expect(scope.songs.songs.map((s) => s.title), [
      'Ballad 2',
      'Other',
      'Ballad',
    ]);
    expect(find.text('“Ballad 2” saved to your songs'), findsOneWidget);
    expect(find.byKey(const ValueKey('own-Ballad 2')), findsOneWidget);
    expect(find.tooltip('More actions for Ballad'), findsOneWidget);
    await tester.tapAt(const Offset(200, 100));
    await tester.pumpAndSettle();
    // Delete asks first; Cancel keeps it.
    await menu('Ballad 2', const Key('ownDelete'));
    expect(find.text('Delete “Ballad 2”?'), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(scope.songs.songs, hasLength(3));
    await _tapKey(tester, const ValueKey('ownMore-Ballad 2'));
    await _tapKey(tester, const Key('ownDelete'));
    await _tapKey(tester, _yes);
    expect(scope.songs.songs, [other, _ballad]);
    expect(find.text('“Ballad 2” deleted'), findsOneWidget);
    expect(find.byKey(const ValueKey('own-Ballad 2')), findsNothing);
    // The one on screen still plays, its title in the dial.
    expect(_inDial('Other'), findsOneWidget);
    await tester.tapAt(const Offset(200, 100));
    await tester.pumpAndSettle();
    // Edit: the song is chosen and its page opens on it.
    await menu('Ballad', const Key('ownEdit'));
    expect(find.byType(SongEditorPage), findsOneWidget);
    expect(_name(tester), 'Ballad');
    await _tap(tester, find.byType(CloseButton));
    expect(_inDial('Ballad'), findsOneWidget);
  });

  testWidgets('deleting the song on screen from the list keeps its chords', (
    tester,
  ) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _songs);
    await _tapKey(tester, const ValueKey('ownMore-Ballad'));
    await _tapKey(tester, const Key('ownDelete'));
    await _tapKey(tester, _yes);
    expect(scope.songs.songs, isEmpty);
    expect(find.textContaining('The songs you save are here'), findsOneWidget);
    await tester.tapAt(const Offset(200, 100));
    await tester.pumpAndSettle();
    expect(_inDial('Ballad'), findsNothing);
    expect(_inDial('G\u00A0major'), findsOneWidget);
  });

  testWidgets('the tempo changed for something else is told, and put back', (
    tester,
  ) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    scope.metronome.setBpm(160);
    await tester.pumpAndSettle();
    await _tapKey(tester, _edit);
    expect(find.textContaining('In the saved song: ♩ = 72'), findsOneWidget);
    await _tapKey(tester, const Key('songPutBack'));
    expect(find.byKey(const Key('songPutBack')), findsNothing);
    expect(scope.metronome.bpm, 72);
    await _tapKey(tester, _save);
    expect(scope.songs.songs.single.bpm, 72);
  });

  testWidgets('bars and second chords taken off come back', (tester) async {
    final minorBlues = Song(
      title: 'Mine',
      pitchClass: 5,
      giro: Progression.minorBlues.giro,
      bpm: 100,
    );
    final scope = await _open(tester, songs: [minorBlues], playing: minorBlues);
    Giro giro() => scope.harmony.music.giro;
    await _tapKey(tester, _edit);
    await _tapKey(tester, SongBars.chordKey(10));
    await _setLength(tester, 4);
    expect(giro().length, 4);
    expect(find.byKey(const Key('songBarDone')), findsNothing);
    await _setLength(tester, 12);
    expect(giro(), Progression.minorBlues.giro);
    await _tapKey(tester, SongBars.chordKey(1));
    const two = Key('songTwoChords');
    await _tapKey(tester, two);
    expect(find.text('Bar 2, second chord'), findsOneWidget);
    await _choose(tester, 3);
    final split = giro();
    expect(split.secondHalf(1), isNotNull);
    expect(split.secondHalf(1), isNot(split.bars[1]));
    await _tapKey(tester, two);
    expect(giro(), Progression.minorBlues.giro);
    await _tapKey(tester, two);
    expect(giro(), split);
    // The first of the two is chosen by touching it.
    await _tapKey(tester, SongBars.chordKey(1));
    expect(find.text('Bar 2, first chord'), findsOneWidget);
  });

  testWidgets('any kind of chord on the note of the bar', (tester) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    await _tapKey(tester, SongBars.chordKey(1));
    await _tapKey(tester, const Key('songChordType'));
    await _tap(tester, find.text('Suspended 4th (sus4)').last);
    expect(giroToText(scope.harmony.music.giro), 'I | Vsus4 | vi | IV');
    // The key, the time signature and the style, each with its sheet.
    await _tapKey(tester, const Key('songBarDone'));
    await _tapKey(tester, const Key('songKey'));
    await _choose(tester, 10);
    await _tapKey(tester, const Key('songSignature'));
    await _tap(tester, find.text('3/4'));
    await _tapKey(tester, const Key('songStyle'));
    await _tap(tester, find.text('Arpeggio').last);
    await _tapKey(tester, _save);
    final saved = scope.songs.songs.single;
    expect(saved.pitchClass, 10);
    expect(saved.signature, TimeSignature.threeFour);
    expect(saved.style, HarmonyStyle.arpeggio);
    expect(scope.songs.ownPlaying(scope.harmony.music), saved);
  });

  testWidgets('saved while it plays from a bar, the music goes on and starts '
      'from the first the next time', (tester) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    await _tapKey(tester, SongBars.chordKey(2));
    await tester.tap(find.byKey(_listen));
    await tester.pump();
    expect(scope.harmony.step, 2);
    await _tapKey(tester, _save);
    expect(scope.harmony.isPlaying, isTrue);
    expect(scope.harmony.goingToBar, isFalse);
    expect(scope.harmony.step, 2);
    expect(scope.harmony.music.startBar, 0);
    await _stop(tester, scope);
    unawaited(scope.harmony.start());
    await tester.pump();
    expect(scope.harmony.step, 0);
    await _stop(tester, scope);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('duplicate keeps the name just written for the copy', (
    tester,
  ) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    await tester.enterText(find.byKey(const Key('songName')), 'My verse');
    await _tapKey(tester, const Key('songMore'));
    await _tap(tester, find.text('Duplicate'));
    expect(_name(tester), 'My verse');
    expect(find.textContaining('Copy of Ballad'), findsOneWidget);
    expect(scope.songs.songs.map((s) => s.title), ['My verse', 'Ballad']);
  });

  testWidgets('duplicate goes on with a copy, delete asks first', (
    tester,
  ) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    await _tapKey(tester, const Key('songMore'));
    await _tap(tester, find.text('Duplicate'));
    expect(_name(tester), 'Ballad 2');
    expect(find.textContaining('Copy of Ballad'), findsOneWidget);
    // It is there already, whatever happens next: closing asks nothing.
    expect(scope.songs.songs.map((s) => s.title), ['Ballad 2', 'Ballad']);
    await _tap(tester, find.byType(CloseButton));
    expect(find.byType(SongEditorPage), findsNothing);
    expect(scope.songs.songs, hasLength(2));
    expect(_inDial('Ballad'), findsOneWidget);
    await _tapKey(tester, _songs);
    await _tapKey(tester, const ValueKey('own-Ballad 2'));
    await _tapKey(tester, _edit);
    await _tapKey(tester, SongBars.chordKey(0));
    await _choose(tester, 1);
    await _tapKey(tester, _save);
    expect(scope.songs.songs.map((s) => s.title), ['Ballad 2', 'Ballad']);
    expect(scope.songs.songs.last, _ballad);
    await _tapKey(tester, _edit);
    await _tapKey(tester, const Key('songMore'));
    await _tap(tester, find.text('Delete'));
    expect(find.text('Delete “Ballad 2”?'), findsOneWidget);
    await _tapKey(tester, _yes);
    expect(find.byType(SongEditorPage), findsNothing);
    expect(scope.songs.songs, [_ballad]);
    expect(find.text('“Ballad 2” deleted'), findsOneWidget);
    // Its chords stay, without a name.
    expect(_inDial('G\u00A0major'), findsOneWidget);
    expect(_inDial('Ballad 2'), findsNothing);
  });

  testWidgets('a chord changed while it plays comes in on the next bar line, '
      'and the song goes on', (tester) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    await tester.tap(find.byKey(_listen));
    // Into the second bar: at 72 BPM one lasts 3.3 s.
    await tester.pump(const Duration(milliseconds: 500));
    while (scope.harmony.step != 1) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await tester.tap(find.byKey(SongBars.chordKey(2)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(TwelveKeys.at(2)));
    await tester.pump();
    expect(scope.harmony.isPlaying, isTrue);
    expect(scope.harmony.leavingBar, 1, reason: 'still heard');
    // The silent piano has no bar line: where the change comes in is tested
    // in harmony_transitions_test.dart. Here, that it goes round to it.
    while (scope.harmony.leavingBar != null || scope.harmony.step != 2) {
      expect(scope.harmony.step, isNot(0), reason: 'not from the top');
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(scope.harmony.currentChord?.root, 11, reason: 'the new chord');
    await _stop(tester, scope);
  });

  testWidgets('while the page is open nothing from outside changes it', (
    tester,
  ) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    for (final (action, args) in <(String, Map<String, Object?>)>[
      ('harmony_play', {'song': 'Hit the Road Jack'}),
      ('metronome_set', {'bpm': 200}),
      ('song_delete', {'title': 'Ballad'}),
    ]) {
      final answer = await scope.actions.call(action, args);
      expect(answer['ok'], isFalse, reason: action);
    }
    // Whoever does it another way is put back.
    scope.harmony.setProgression(Progression.blues);
    scope.metronome.setBpm(200);
    await tester.pumpAndSettle();
    expect(scope.harmony.music.giro, _ballad.giro);
    expect(scope.metronome.bpm, 72);
    // A song that arrives waits, with a notice that says why.
    await tester.binding.handlePushRoute(
      '/song?${songLink(_ballad.retitled('Other')).split('#').last}',
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Save or close the song'), findsOneWidget);
    expect(_name(tester), 'Ballad');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('a song sent opens on its page and is kept only if saved', (
    tester,
  ) async {
    final scope = await _open(tester);
    scope.navigation.open(AppSection.metronome);
    await tester.pumpAndSettle();
    final link = '/song?${songLink(_ballad).split('#').last}';
    await tester.binding.handlePushRoute(link);
    await tester.pumpAndSettle();
    expect(find.text('Song received'), findsOneWidget);
    expect(_name(tester), 'Ballad');
    expect(scope.songs.songs, isEmpty);
    await _tapKey(tester, _save);
    expect(scope.songs.songs, [_ballad]);
    expect(scope.navigation.section, AppSection.harmony);
    // The same one again is only played, whatever name it has here.
    scope.songs.save(_ballad.retitled('Lullaby'), replacing: 'Ballad');
    scope.harmony.setProgression(Progression.blues);
    await tester.binding.handlePushRoute(link);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SongEditorPage), findsNothing);
    expect(find.textContaining('“Lullaby” is already'), findsOneWidget);
    expect(scope.harmony.music.giro, _ballad.giro);
    await tester.pump(const Duration(seconds: 5));
    await tester.binding.handlePushRoute('/song?title=X&key=G&chords=wrong');
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('This song cannot be read'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('a song is pasted in a field that shows what it found', (
    tester,
  ) async {
    await _open(tester);
    await _tapKey(tester, _songs);
    await _tap(tester, find.text('My songs'));
    const field = Key('songLinkField');
    const open = Key('songLinkOpen');
    bool canOpen() => tester.widget<TextButton>(find.byKey(open)).enabled;
    _copy(tester, null);
    await _tapKey(tester, const Key('importSong'));
    await _tap(tester, find.text('From a link'));
    expect(find.text('Import from a link'), findsOneWidget);
    expect(canOpen(), isFalse);
    // Nothing copied: the field says so.
    await _tapKey(tester, const Key('songLinkPaste'));
    expect(find.textContaining('No song to paste'), findsOneWidget);
    for (final (text, error) in [
      ('Hello', 'There is no song link here.'),
      ('lowend://song?title=X', 'This song cannot be read'),
    ]) {
      await tester.enterText(find.byKey(field), text);
      await tester.pump();
      expect(find.textContaining(error), findsOneWidget, reason: text);
      expect(canOpen(), isFalse);
    }
    // The whole message, pasted with the button: the song is shown first.
    _copy(tester, 'Ballad\nG | D\n\n${songLink(_ballad)}\nciao');
    await _tapKey(tester, const Key('songLinkPaste'));
    expect(find.text('Ballad'), findsOneWidget);
    expect(find.textContaining('G major'), findsOneWidget);
    expect(canOpen(), isTrue);
    await _tapKey(tester, open);
    expect(find.text('Song received'), findsOneWidget);
    expect(_name(tester), 'Ballad');
  });

  testWidgets('a message with many songs keeps them all at once', (
    tester,
  ) async {
    final scope = await _open(tester);
    await _tapKey(tester, _songs);
    await _tap(tester, find.text('My songs'));
    await _tapKey(tester, const Key('importSong'));
    await _tap(tester, find.text('From a link'));
    final songs = [_ballad, _ballad.retitled('Other')];
    _copy(tester, songsMessage(songs));
    await _tapKey(tester, const Key('songLinkPaste'));
    expect(find.text('2 songs found'), findsOneWidget);
    expect(find.text('Ballad, Other'), findsOneWidget);
    await _tapKey(tester, const Key('songLinkOpen'));
    expect(find.byType(SongEditorPage), findsNothing);
    expect(find.text('2 songs saved to yours'), findsOneWidget);
    expect(scope.songs.songs, songs);
  });

  testWidgets('Cancel in the link field opens nothing', (tester) async {
    await _open(tester);
    await _tapKey(tester, _songs);
    await _tap(tester, find.text('My songs'));
    await _tapKey(tester, const Key('importSong'));
    await _tap(tester, find.text('From a link'));
    await tester.enterText(
      find.byKey(const Key('songLinkField')),
      songLink(_ballad),
    );
    await tester.pump();
    await _tap(tester, find.text('Cancel'));
    expect(find.byType(SongEditorPage), findsNothing);
    expect(find.text('Import from a link'), findsNothing);
  });

  /// The picture of [song] as it is sent; the drawing is real work, outside
  /// the test's clock.
  Future<Uint8List> pictureOf(WidgetTester tester, Song song) async =>
      (await tester.runAsync(
        () async => songPicture(song, await loadSongQrMark()),
      ))!;

  /// Lets a picture be drawn or read, then shows what came of it.
  Future<void> work(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('a song is imported from a picture with its QR code', (
    tester,
  ) async {
    final pictures = FakeSongPictures();
    final scope = await _open(tester, pictures: pictures);
    await _tapKey(tester, _songs);
    await _tap(tester, find.text('My songs'));
    Future<void> import(Uint8List? picture, Finder expected) async {
      pictures.next = picture;
      await _tapKey(tester, const Key('importSong'));
      await tester.tap(find.text('From a picture with a QR code'));
      await tester.pump(const Duration(milliseconds: 500));
      await work(tester, () => expected.evaluate().isNotEmpty);
      expect(expected, findsOneWidget);
    }

    // Closed without a choice, nothing is said.
    await import(null, find.text('Import'));
    await import(
      Uint8List.fromList([1, 2, 3]),
      find.textContaining('No song found in this picture'),
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await import(await pictureOf(tester, _ballad), find.text('Song received'));
    await tester.pumpAndSettle();
    expect(_name(tester), 'Ballad');
    expect(scope.songs.songs, isEmpty);
  });

  testWidgets('a picture shared from a chat opens its song', (tester) async {
    final pictures = FakeSongPictures();
    final scope = await _open(tester, pictures: pictures);
    scope.navigation.open(AppSection.metronome);
    await tester.pumpAndSettle();
    pictures.incoming.add(null);
    final nothing = find.textContaining('No song found in this picture');
    await work(tester, () => nothing.evaluate().isNotEmpty);
    expect(nothing, findsOneWidget);
    pictures.incoming.add(await pictureOf(tester, _ballad));
    final received = find.text('Song received');
    await work(tester, () => received.evaluate().isNotEmpty);
    expect(received, findsOneWidget);
    expect(_name(tester), 'Ballad');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('sharing shows the QR code, and sends it with the message', (
    tester,
  ) async {
    final song = _ballad.retitled('Ballad', artist: 'Low End');
    final pictures = FakeSongPictures();
    await _open(tester, songs: [song], playing: song, pictures: pictures);
    await _tapKey(tester, _songs);
    expect(find.text('Low End'), findsOneWidget);
    await _tap(tester, find.tooltip('Share Ballad'));
    expect(find.byType(SongSharePage), findsOneWidget);
    expect(find.bySemanticsLabel('QR code of Ballad'), findsOneWidget);
    // Sent before the picture is ready, the message goes by itself; there is
    // no share sheet here, so it is copied.
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    const share = MethodChannel('low_end/share');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      share,
      (_) async => false,
    );
    addTearDown(() {
      for (final channel in [SystemChannels.platform, share]) {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        );
      }
    });
    pictures.shares = false;
    await _tapKey(tester, const Key('songSend'));
    expect(songFromMessage(copied!), song);
    await tester.pump(const Duration(seconds: 5));
    pictures.shares = true;
    // Again until the picture is drawn.
    for (var i = 0; i < 100 && pictures.shared.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('songSend')));
      await tester.pump();
    }
    final (:picture, :name, :text) = pictures.shared.first;
    expect(name, 'Ballad');
    expect(songFromMessage(text), song);
    expect(await tester.runAsync(() => songFromPicture(picture)), song);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    // Back to the list it came from.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('importSong')), findsOneWidget);
  });

  testWidgets('the artist is written on the page, and comes from an example', (
    tester,
  ) async {
    final scope = await _open(tester);
    await scope.actions.call('harmony_set', {'song': 'Stand by Me'});
    await tester.pumpAndSettle();
    await _tapKey(tester, _edit);
    const field = Key('songArtist');
    String artist() =>
        tester.widget<TextField>(find.byKey(field)).controller!.text;
    expect(artist(), 'Ben E. King');
    await tester.enterText(find.byKey(field), ' The  Band');
    await tester.pumpAndSettle();
    // Something to lose, also when it is all that changed.
    await _tap(tester, find.byType(CloseButton));
    await _tap(tester, find.text('Keep editing'));
    await _tapKey(tester, _save);
    expect(scope.songs.songs.single.artist, 'The Band');
    expect(scope.songs.songs.single.title, 'Stand by Me 2');
    await _tapKey(tester, _edit);
    expect(artist(), 'The Band');
  });

  testWidgets('with no artist its field is closed: a touch opens it to write', (
    tester,
  ) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    const field = Key('songArtist');
    const open = Key('songArtistOpen');
    expect(find.byKey(field), findsNothing);
    final bars = tester.getTopLeft(find.byKey(SongBars.chordKey(0))).dy;
    await _tapKey(tester, open);
    expect(find.byKey(open), findsNothing);
    expect(
      tester.widget<TextField>(find.byKey(field)).focusNode!.hasFocus,
      isTrue,
    );
    expect(
      tester.getTopLeft(find.byKey(SongBars.chordKey(0))).dy,
      greaterThan(bars),
    );
    // What is typed goes there, not in the name.
    tester.testTextInput.enterText('The Band');
    await tester.pumpAndSettle();
    await _tapKey(tester, _save);
    expect(scope.songs.songs.single.artist, 'The Band');
    expect(scope.songs.songs.single.title, 'Ballad');
  });

  testWidgets('an artist left empty closes again, on Done or on a bar', (
    tester,
  ) async {
    await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    const field = Key('songArtist');
    const open = Key('songArtistOpen');
    await _tapKey(tester, open);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byKey(field), findsNothing);
    await _tapKey(tester, open);
    await _tapKey(tester, SongBars.chordKey(0));
    expect(find.byKey(field), findsNothing);
    // With something in it, it stays.
    await _tapKey(tester, const Key('songBarDone'));
    await _tapKey(tester, open);
    await tester.enterText(find.byKey(field), 'The Band');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byKey(field), findsOneWidget);
  });

  testWidgets('the longest name is read whole, on more lines', (tester) async {
    await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    const name = Key('songName');
    final line = tester.getSize(find.byKey(name)).height;
    final long = ('Somewhere ' * 5).substring(0, Song.titleLength);
    await tester.enterText(find.byKey(name), '$long\n');
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byKey(name)).controller!.text,
      isNot(contains('\n')),
    );
    expect(tester.getSize(find.byKey(name)).height, greaterThan(line));
    final text = tester.state<EditableTextState>(
      find.descendant(
        of: find.byKey(name),
        matching: find.byType(EditableText),
      ),
    );
    // Nothing scrolled out of sight.
    expect(text.renderEditable.maxScrollExtent, 0);
  });

  testWidgets('the chords can go back to those the page opened on', (
    tester,
  ) async {
    final scope = await _open(tester, songs: [_ballad], playing: _ballad);
    await _tapKey(tester, _edit);
    const restore = Key('songRestore');
    expect(find.byKey(restore), findsNothing);
    await _tapKey(tester, SongBars.chordKey(1));
    await _choose(tester, 2);
    await _setLength(tester, 8);
    await _tapKey(tester, const Key('songBarDone'));
    await _tapKey(tester, const Key('songStyle'));
    await _tap(tester, find.text('Arpeggio').last);
    await _tapKey(tester, restore);
    await _tap(tester, find.text('Cancel'));
    expect(scope.harmony.music.giro, isNot(_ballad.giro));
    await _tapKey(tester, restore);
    await _tapKey(tester, _yes);
    expect(scope.harmony.music.giro, _ballad.giro);
    expect(find.byKey(restore), findsNothing);
    // Only the chords: the rest is as chosen.
    expect(scope.harmony.style, HarmonyStyle.arpeggio);
    // Longer again, the bars added are not those thrown away.
    await _setLength(tester, 8);
    expect(scope.harmony.music.giro.bars, [
      ..._ballad.giro.bars,
      ..._ballad.giro.bars,
    ]);
    await _tapKey(tester, _save);
    expect(scope.songs.songs.single.style, HarmonyStyle.arpeggio);
  });

  testWidgets('a song started from nothing has no chords to go back to', (
    tester,
  ) async {
    await _open(tester);
    await _tapKey(tester, _songs);
    await _tap(tester, find.text('My songs'));
    await _tapKey(tester, const Key('newSong'));
    await _choose(tester, 0);
    await _choose(tester, 3);
    expect(find.byKey(const Key('songRestore')), findsNothing);
  });

  testWidgets('a song with the chords of the menu still goes by its title', (
    tester,
  ) async {
    await _open(tester, songs: [_ballad], playing: _ballad);
    expect(Progression.of(_ballad.giro), isNotNull);
    // In the middle of the dial and in the field.
    expect(find.text('Ballad'), findsNWidgets(2));
    await _tapKey(tester, _songs);
    expect(find.text('I–V–vi–IV · G major'), findsOneWidget);
  });

  testWidgets('the menu has the progression of the song on screen, and '
      'another chosen is no longer that song', (tester) async {
    final scope = await _open(tester, songs: [_ballad.retitled('Own')]);
    final own = _ballad.retitled('Split');
    scope.songs.save(
      Song(
        title: own.title,
        pitchClass: 7,
        giro: giroFromText('I | vi | IV V | I'),
        bpm: 90,
      ),
    );
    await scope.actions.call('harmony_set', {'song': 'Split'});
    await tester.pumpAndSettle();
    // In the field its title, not the numerals that the bars already have.
    expect(find.text('I–vi–IV V–I'), findsNothing);
    expect(find.text('Split'), findsNWidgets(2));
    await _tapKey(tester, const Key('progressionMenu'));
    expect(find.text('The open song'), findsOneWidget);
    // Beside those in the middle of the dial and in the field.
    expect(find.text('Split'), findsNWidgets(3));
    await _tap(tester, find.text('I–V–vi–IV'));
    // The chords of "Own", but it is not the song that was chosen.
    expect(scope.songs.playing(scope.harmony.music), isNull);
    expect(_inDial('I–V–vi–IV'), findsOneWidget);
    expect(_inDial('G\u00A0major'), findsOneWidget);
    // And the pencil then starts a new song from them.
    await _tapKey(tester, _edit);
    expect(_name(tester), 'Song 1');
    expect(find.text('New song'), findsOneWidget);
  });
}
