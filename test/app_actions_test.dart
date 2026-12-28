import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/actions/app_actions.dart';
import 'package:low_end/app/about.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/pitch.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/track_files.dart';
import 'package:low_end/audio/track_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/metronome/metronome_controller.dart';
import 'package:low_end/features/player/player_controller.dart';
import 'package:low_end/features/tuner/tuner_controller.dart';
import 'package:low_end/features/tuner/tuner_tuning.dart';

/// [samples] of a sine at [hz], at 16 kHz, loud enough to be heard.
Float64List sine(double hz, int samples) => Float64List.fromList([
  for (var i = 0; i < samples; i++)
    0.5 * math.sin(2 * math.pi * hz * i / 16000),
]);

void main() {
  late SilentToneOutput output;
  late FakeMicInput mic;
  late AppSettings settings;
  late AppActions actions;
  late SilentTrackOutput track;
  late FakeTrackFiles files;
  late AppNavigation navigation;

  setUp(() {
    output = SilentToneOutput();
    mic = FakeMicInput();
    settings = AppSettings();
    track = SilentTrackOutput();
    files = FakeTrackFiles(
      next: const TrackRef(uri: 'content://song', name: 'Blue Bossa.mp3'),
    );
    navigation = AppNavigation();
    actions = AppActions(
      harmony: HarmonyController(output),
      metronome: MetronomeController(SilentClickOutput()),
      tuner: TunerController(mic),
      player: PlayerController(track, files),
      navigation: navigation,
      settings: settings,
    );
  });

  test('docs/llm-actions.json matches the action catalog', () {
    // Regenerate with: flutter test --update-goldens
    final file = File('docs/llm-actions.json');
    if (autoUpdateGoldenFiles) file.writeAsStringSync(exportActions());
    // Git on Windows may check the file out with CRLF line endings.
    final text = file.readAsStringSync().replaceAll('\r\n', '\n');
    expect(text, exportActions());
  });

  test('rate_app opens the Google Play page, also from a link', () async {
    final opened = <String>[];
    final rating = AppActions(
      harmony: HarmonyController(output),
      metronome: MetronomeController(SilentClickOutput()),
      tuner: TunerController(mic),
      player: PlayerController(track, files),
      navigation: navigation,
      settings: settings,
      openLink: (url) async => opened.add(url),
    );
    expect((await rating.call('rate_app'))['ok'], true);
    expect((await rating.call('rate_app', const {}, true))['ok'], true);
    expect(opened, [playStoreUrl, playStoreUrl]);
    expect(
      playStoreUrl,
      'https://play.google.com/store/apps/details?id=com.luigir86.low_end',
    );
    // Nothing else moves: the section and the sounds stay as they were.
    expect(navigation.section, AppNavigation().section);
  });

  test('share_app opens the share sheet, also from a link', () async {
    var shared = 0;
    final sharing = AppActions(
      harmony: HarmonyController(output),
      metronome: MetronomeController(SilentClickOutput()),
      tuner: TunerController(mic),
      player: PlayerController(track, files),
      navigation: navigation,
      settings: settings,
      shareApp: () async => shared++,
    );
    expect((await sharing.call('share_app'))['ok'], true);
    expect((await sharing.call('share_app', const {}, true))['ok'], true);
    expect(shared, 2);
    // Without a share sheet (some tests) it says so.
    final none = await actions.call('share_app');
    expect(none['ok'], false);
    expect(none['error'], 'Sharing is not available here.');
  });

  test('a link cannot change the saved settings, a direct call can', () async {
    for (final (name, args) in [
      ('set_reference_pitch', <String, Object?>{'hz': 442}),
      ('settings_set', <String, Object?>{'language': 'it'}),
    ]) {
      final refused = await actions.call(name, args, true);
      expect(refused['ok'], false, reason: name);
      expect('${refused['error']}', contains('link'));
    }
    expect(settings.a4, 440);
    expect(settings.languageCode, isNull);
    expect(
      (await actions.call('set_reference_pitch', {'hz': 442}))['ok'],
      true,
    );
    expect(settings.a4, 442);
    // The harmless actions still work from a link.
    expect((await actions.call('harmony_stop', const {}, true))['ok'], true);
  });

  test(
    'a link cannot listen, record, close or rename; a direct call can',
    () async {
      for (final (name, args) in [
        ('tuner_start', <String, Object?>{}),
        ('player_record', <String, Object?>{}),
        ('player_record_stop', <String, Object?>{'discard': true}),
        ('player_close', <String, Object?>{}),
        ('player_take_rename', <String, Object?>{'name': 'x'}),
      ]) {
        final refused = await actions.call(name, args, true);
        expect(refused['ok'], false, reason: name);
        expect('${refused['error']}', contains('link'), reason: name);
        // Called directly it gets past the link check (it may fail for
        // another reason here: nothing is open, no recorder).
        final direct = await actions.call(name, args);
        expect('${direct['error']}', isNot(contains('link')), reason: name);
      }
      // Starting and stopping the sound is still fine from a link.
      expect(
        (await actions.call('metronome_stop', const {}, true))['ok'],
        true,
      );
    },
  );

  test('reads note names in English and Italian', () {
    expect(parseNote('A'), (pitchClass: 9, octave: null));
    expect(parseNote('Bb1'), (pitchClass: 10, octave: 1));
    expect(parseNote('f♯'), (pitchClass: 6, octave: null));
    expect(parseNote('Sol2'), (pitchClass: 7, octave: 2));
    expect(parseNote('sib'), (pitchClass: 10, octave: null));
    expect(parseNote('do#3'), (pitchClass: 1, octave: 3));
    expect(parseNote('H'), isNull);
  });

  test('plays and stops the harmony with its settings', () async {
    final result = await actions.call('harmony_play', {
      'note': 'D',
      'voicing': 'chord',
      'chord': 'minor',
    });
    expect(result['ok'], isTrue);
    final harmony = (result['state']! as Map)['harmony'] as Map;
    expect(harmony['playing'], isTrue);
    expect(harmony['note'], 'D3');
    expect(harmony['voicing'], 'chord');
    expect(harmony['chord'], 'minor');
    expect(output.frequencies, hasLength(3));

    await actions.call('harmony_stop');
    expect(output.frequencies, isEmpty);
  });

  test(
    'the Harmony actions and section answer to their former names too',
    () async {
      expect((await actions.call('drone_play', {'note': 'E'}))['ok'], isTrue);
      expect(actions.state()['harmony'], containsPair('playing', true));
      expect((await actions.call('drone_stop'))['ok'], isTrue);
      expect(actions.state()['harmony'], containsPair('playing', false));
      await actions.call('open_section', {'section': 'tuner'});
      await actions.call('open_section', {'section': 'drone'});
      expect(navigation.section, AppSection.harmony);
    },
  );

  test('a link with a former Harmony name still plays', () async {
    final link = AppActions.parseLink(
      Uri.parse('lowend://action/drone_play?note=A&voicing=chord'),
    );
    expect(link, isNotNull);
    final (name, args) = link!;
    expect(name, 'harmony_play');
    expect((await actions.call(name, args, true))['ok'], isTrue);
    expect(actions.state()['harmony'], containsPair('playing', true));
    expect(
      AppActions.parseLink(Uri.parse('lowend://action/drone_stop'))?.$1,
      'harmony_stop',
    );
  });

  test(
    'the Turnaround, out of the menu, gives the ii–V–I, its chords',
    () async {
      final result = await actions.call('harmony_set', {
        'voicing': 'progression',
        'progression': 'oneSixTwoFive',
      });
      expect(result['ok'], isTrue);
      expect(actions.harmony.music.progression, Progression.twoFiveOne);
      // Kept with it before 1.9.1: Harmony opens on the ii–V–I in that key.
      final setup = harmonySetupFromJson({
        'key': 5,
        'voicing': 'progression',
        'progression': 'oneSixTwoFive',
      })!;
      expect(setup.giro, Progression.twoFiveOne.giro);
      expect(setup.pitchClass, 5);
    },
  );

  test('starts a progression from a bar of it (RF-ARM-20)', () async {
    var result = await actions.call('harmony_set', {
      'voicing': 'progression',
      'progression': 'blues',
      'note': 'F',
      'start_bar': 5,
    });
    expect(result['ok'], isTrue);
    expect(((result['state']! as Map)['harmony'] as Map)['start_bar'], 5);
    expect(actions.harmony.music.startBar, 4);
    // Out of the progression: refused, nothing changed.
    result = await actions.call('harmony_set', {'start_bar': 13});
    expect(result['ok'], isFalse);
    result = await actions.call('harmony_set', {'start_bar': 2.5});
    expect(result['ok'], isFalse);
    // A four-bar progression in the same call: checked against it.
    result = await actions.call('harmony_set', {
      'progression': 'twoFiveOne',
      'start_bar': 5,
    });
    expect(result['ok'], isFalse);
    expect(actions.harmony.music.progression, Progression.blues);
    // A new progression starts from its first bar.
    result = await actions.call('harmony_set', {'progression': 'twoFiveOne'});
    expect(((result['state']! as Map)['harmony'] as Map)['start_bar'], 1);
    result = await actions.call('harmony_play', {'start_bar': 3});
    final harmony = (result['state']! as Map)['harmony'] as Map;
    expect(harmony['start_bar'], 3);
    expect(harmony['progression_step'], 2);
    // One chord in the bar: no half to tell.
    expect(harmony['progression_half'], isNull);
    // A bar of two chords (RF-ARM-21) tells which one plays.
    actions.harmony.setGiro(
      Giro(
        const [GiroChord(0, 0, ChordQuality.major)],
        secondHalves: const [GiroChord(4, 7, ChordQuality.dominant)],
      ),
    );
    result = await actions.call('get_state');
    expect(
      ((result['state']! as Map)['harmony'] as Map)['progression_half'],
      1,
    );
    await actions.call('harmony_stop');
  });

  test('sets the held tone of Harmony', () async {
    var result = await actions.call('harmony_set', {'held_tone': true});
    expect(result['ok'], isTrue);
    expect(((result['state']! as Map)['harmony'] as Map)['held_tone'], isTrue);
    expect(actions.harmony.continuous, isTrue);
    result = await actions.call('harmony_set', {'held_tone': 'maybe'});
    expect(result['ok'], isFalse);
    result = await actions.call('harmony_set', {'held_tone': false});
    expect(actions.harmony.continuous, isFalse);
  });

  test('the held tone is also the fifth style, as in the menu', () async {
    var result = await actions.call('harmony_set', {'style': 'arpeggio'});
    result = await actions.call('harmony_set', {'style': 'tone'});
    expect(result['ok'], isTrue);
    var harmony = (result['state']! as Map)['harmony'] as Map;
    expect(harmony['style'], 'tone');
    expect(harmony['held_tone'], isTrue);
    // A piano style brings the piano back.
    result = await actions.call('harmony_set', {'style': 'walking'});
    harmony = (result['state']! as Map)['harmony'] as Map;
    expect(harmony['style'], 'walking');
    expect(actions.harmony.continuous, isFalse);
    // held_tone false goes back to the style last chosen.
    await actions.call('harmony_set', {'held_tone': true});
    await actions.call('harmony_set', {'held_tone': false});
    expect(actions.harmony.style, HarmonyStyle.walking);
    // The two must agree.
    result = await actions.call('harmony_set', {
      'style': 'beat',
      'held_tone': true,
    });
    expect(result['ok'], isFalse);
    expect(actions.harmony.style, HarmonyStyle.walking);
  });

  test('changes and reports the settings', () async {
    await actions.call('set_reference_pitch', {'hz': 415});
    expect(settings.a4, 415);
    await actions.call('set_reference_pitch', {'hz': 432});
    expect(settings.a4, 432);
    await actions.call('set_reference_pitch', {'hz': 438});
    final result = await actions.call('settings_set', {
      'language': 'it',
      'note_names': 'letters',
    });
    expect((result['state']! as Map)['settings'], {
      'reference_pitch_hz': 438.0,
      'language': 'it',
      'note_names': 'letters',
      'transposition': 'c',
      'octave_numbering': 'scientific',
      'tuner_instrument': 'chromatic',
      'in_tune_cents': 5.0,
      'circle_layout': 'fifths',
      'keep_screen_on': true,
      'lock_gestures': false,
      'harmony_all_bars': false,
    });
    expect(settings.a4, 438);
    await actions.call('settings_set', {'language': 'system'});
    expect(settings.languageCode, isNull);
  });

  test('every setting on the settings page is an action too', () async {
    final result = await actions.call('settings_set', {
      'octave_numbering': 'italian',
      'tuner_instrument': 'violin',
      'in_tune_cents': 2,
      'circle_layout': 'chromatic',
      'keep_screen_on': false,
      'lock_gestures': true,
      'harmony_all_bars': true,
    });
    expect(result['ok'], true);
    expect(settings.allBars, isTrue);
    expect(settings.octaveNumbering, OctaveNumbering.italian);
    expect(settings.tuning, TunerTuning.violin);
    expect(settings.inTuneCents, 2);
    expect(settings.circleLayout, CircleLayout.chromatic);
    expect(settings.keepScreenOn, isFalse);
    expect(settings.gesturesLocked, isTrue);
    await actions.call('settings_set', {'tuner_instrument': 'chromatic'});
    expect(settings.tuning, TunerTuning.chromatic);
    // One wrong value and nothing changes.
    final refused = await actions.call('settings_set', {
      'in_tune_cents': 3,
      'circle_layout': 'fifths',
    });
    expect(refused['ok'], false);
    expect(settings.circleLayout, CircleLayout.chromatic);
  });

  test('the tuner state reads the strings of the instrument chosen', () async {
    settings.setTunerInstrument(TunerTuning.bass);
    settings.setTransposition(Transposition.bFlat);
    await actions.call('tuner_start');
    // A low E a little flat: the bass's fourth string.
    mic.add(sine(40.8, 16000 * 2));
    final state = (await actions.call('get_state'))['state']! as Map;
    final reading = (state['tuner'] as Map)['reading'] as Map;
    expect(reading['target'], 'E1');
    // The strings sound as written: no transposition outside the chromatic.
    expect(reading['written'], 'E1');
  });

  test('an example song and the spelling of the key are actions', () async {
    var result = await actions.call('harmony_set', {'song': 'Blue Bossa'});
    expect(result['ok'], true);
    expect(actions.harmony.music.voicing, HarmonyVoicing.progression);
    expect(actions.harmony.music.note.pitchClass, 0);
    expect(actions.metronome.bpm, 126);
    expect(
      (await actions.call('harmony_set', {'song': 'Yesterday'}))['ok'],
      false,
    );
    result = await actions.call('harmony_set', {'note': 'F#', 'flat': true});
    expect(actions.harmony.music.spelledFlat(6), isTrue);
    expect(((result['state']! as Map)['harmony'] as Map)['flat'], true);
    await actions.call('harmony_set', {'flat': false});
    expect(actions.harmony.music.spelledFlat(6), isFalse);
  });

  test('the time signature is an action, checked with the tempo', () async {
    var result = await actions.call('metronome_set', {
      'time_signature': '7/8',
      'bpm': 300,
    });
    expect(result['ok'], true);
    expect(actions.metronome.signature.label, '7/8');
    expect(actions.metronome.bpm, 300);
    // 300 is too fast for quarter notes: refused, and nothing changes.
    result = await actions.call('metronome_set', {
      'time_signature': '4/4',
      'bpm': 300,
    });
    expect(result['ok'], false);
    expect(actions.metronome.signature.label, '7/8');
    expect(
      (await actions.call('metronome_set', {'time_signature': '4/3'}))['ok'],
      false,
    );
  });

  test('the actions name every example song, in the order on screen', () {
    final action = AppActions.catalog.firstWhere(
      (a) => a.name == 'harmony_set',
    );
    final text = (action.parameters['song']! as Map)['description'] as String;
    final places = [for (final s in exampleSongs) text.indexOf(s.title)];
    expect(places, everyElement(isNonNegative));
    expect(places, [...places]..sort());
  });

  test('starting the tuner shows it, leaving it turns the mic off', () async {
    await actions.call('open_section', {'section': 'metronome'});
    final result = await actions.call('tuner_start');
    final state = result['state']! as Map;
    expect(state['section'], 'tuner');
    expect((state['tuner'] as Map)['status'], 'listening');
    expect(mic.isCapturing, isTrue);

    await actions.call('tuner_stop');
    expect(mic.isCapturing, isFalse);
  });

  test('explains wrong calls instead of failing', () async {
    expect(await actions.call('fly'), {
      'ok': false,
      'error': 'Unknown action "fly".',
    });
    expect(
      (await actions.call('set_reference_pitch', {'hz': 446}))['error'],
      contains('whole number from 415 to 445'),
    );
    expect(
      (await actions.call('harmony_set', {'chord': 'ninth'}))['error'],
      contains('must be one of'),
    );
    expect(
      (await actions.call('harmony_set', {'octave': 2}))['error'],
      contains('no parameter'),
    );
  });

  test('turns links into actions with typed arguments', () {
    final (name, args) = AppActions.parseLink(
      Uri.parse('lowend://action/harmony_play?note=A&voicing=chord'),
    )!;
    expect(name, 'harmony_play');
    expect(args, {'note': 'A', 'voicing': 'chord'});
    expect(
      AppActions.parseLink(
        Uri.parse('lowend://action/set_reference_pitch?hz=442'),
      )?.$2,
      {'hz': 442},
    );
    expect(AppActions.parseLink(Uri.parse('/tuner_stop'))?.$1, 'tuner_stop');
    expect(AppActions.parseLink(Uri.parse('/settings')), isNull);
  });

  group('the Player', () {
    Map<String, Object?> player(Map<String, Object?> result) =>
        (result['state']! as Map)['player']! as Map<String, Object?>;

    test('is in the state: no track, then the one open', () async {
      var state = player(await actions.call('get_state'));
      expect(state, {
        'track': null,
        'playing': false,
        'position_s': 0.0,
        'speed_percent': 100,
        'loop': null,
        'problem': null,
        'take': false,
        'take_name': null,
        'recording': 'idle',
      });
      await actions.call('player_open');
      state = player(await actions.call('get_state'));
      expect(state['track'], {'name': 'Blue Bossa.mp3', 'duration_s': 360.0});
      expect(state['playing'], false);
    });

    test('player_open shows the Player and opens the chooser', () async {
      final result = await actions.call('player_open');
      expect(result['ok'], isTrue);
      expect(files.picks, 1);
      expect(navigation.section, AppSection.player);
      expect(player(result)['track'], isNotNull);
    });

    test('a file that cannot be opened is in the state', () async {
      track.failWith = TrackOpenException(TrackProblem.missing);
      final result = await actions.call('player_open');
      expect(result['ok'], isTrue);
      expect(player(result)['problem'], 'missing');
      expect(player(result)['track'], isNull);
    });

    test('plays, pauses and moves, only with a track', () async {
      var result = await actions.call('player_play');
      expect(result['ok'], isFalse);
      expect('${result['error']}', contains('player_open'));
      result = await actions.call('player_seek', {'seconds': 10});
      expect(result['ok'], isFalse);

      await actions.call('player_open');
      navigation.open(AppSection.metronome);
      result = await actions.call('player_play');
      expect(result['ok'], isTrue);
      // A start opens its own section.
      expect(navigation.section, AppSection.player);
      expect(player(result)['playing'], isTrue);
      expect(track.playing, isTrue);

      result = await actions.call('player_seek', {'seconds': 72.5});
      expect(player(result)['position_s'], 72.5);
      result = await actions.call('player_seek', {'seconds': 9999});
      expect(player(result)['position_s'], 360.0);

      result = await actions.call('player_pause');
      expect(player(result)['playing'], isFalse);
      expect(track.playing, isFalse);
      expect(player(result)['position_s'], 360.0);
    });

    test('player_seek checks its argument', () async {
      await actions.call('player_open');
      for (final bad in [-1, 'soon', null]) {
        final result = await actions.call('player_seek', {'seconds': bad});
        expect(result['ok'], isFalse, reason: '$bad');
      }
      expect((await actions.call('player_seek'))['ok'], isFalse);
    });

    test('speed: a whole number from 50 to 125, with a track', () async {
      var result = await actions.call('player_speed', {'percent': 80});
      expect(result['ok'], isFalse);
      await actions.call('player_open');
      result = await actions.call('player_speed', {'percent': 80});
      expect(player(result)['speed_percent'], 80);
      expect(track.speed, 0.8);
      for (final bad in [49, 126, 80.5, 'slow', null]) {
        result = await actions.call('player_speed', {'percent': bad});
        expect(result['ok'], isFalse, reason: '$bad');
      }
      expect(player(await actions.call('get_state'))['speed_percent'], 80);
    });

    test('loop: set, off, on again, and the points are in the state', () async {
      await actions.call('player_open');
      var result = await actions.call('player_loop');
      expect(result['ok'], isFalse, reason: 'no points marked');
      result = await actions.call('player_loop', {'start': 10});
      expect(result['ok'], isFalse, reason: 'both or neither');
      result = await actions.call('player_loop', {'start': 10, 'end': 10.5});
      expect(result['ok'], isFalse, reason: 'at least a second');

      result = await actions.call('player_loop', {'start': 30, 'end': 20});
      expect(player(result)['loop'], {
        'start_s': 20.0,
        'end_s': 30.0,
        'on': true,
      });
      expect(track.loop, isNotNull);

      result = await actions.call('player_loop_off');
      expect(player(result)['loop'], {
        'start_s': 20.0,
        'end_s': 30.0,
        'on': false,
      });
      expect(track.loop, isNull);

      result = await actions.call('player_loop');
      expect(player(result)['loop'], {
        'start_s': 20.0,
        'end_s': 30.0,
        'on': true,
      });

      // A point outside the loop turns it off.
      result = await actions.call('player_seek', {'seconds': 100});
      expect((player(result)['loop']! as Map)['on'], false);
      result = await actions.call('player_loop_clear');
      expect(player(result)['loop'], isNull);
    });

    test('mark and nudge move the points', () async {
      await actions.call('player_open');
      await actions.call('player_seek', {'seconds': 10});
      var result = await actions.call('player_mark', {'edge': 'start'});
      expect(player(result)['loop'], {
        'start_s': 9.9,
        'end_s': null,
        'on': false,
      });
      result = await actions.call('player_loop_nudge', {
        'edge': 'end',
        'seconds': 1,
      });
      expect(result['ok'], isFalse, reason: 'B is not marked');
      await actions.call('player_seek', {'seconds': 20});
      result = await actions.call('player_mark', {'edge': 'end'});
      expect((player(result)['loop']! as Map)['on'], true);
      result = await actions.call('player_loop_nudge', {
        'edge': 'start',
        'seconds': -0.1,
      });
      expect((player(result)['loop']! as Map)['start_s'], 9.8);
      for (final bad in [
        {'edge': 'middle', 'seconds': 1},
        {'edge': 'start', 'seconds': 11},
        {'edge': 'start'},
        {'seconds': 1},
      ]) {
        result = await actions.call('player_loop_nudge', bad);
        expect(result['ok'], isFalse, reason: '$bad');
      }
      result = await actions.call('player_mark', {'edge': 'both'});
      expect(result['ok'], isFalse);
    });

    test('open_section shows it; a link seeks with a number', () async {
      var result = await actions.call('open_section', {'section': 'player'});
      expect(result['ok'], isTrue);
      expect(navigation.section, AppSection.player);
      expect((result['state']! as Map)['section'], 'player');
      final (name, args) = AppActions.parseLink(
        Uri.parse('lowend://action/player_seek?seconds=12'),
      )!;
      expect(name, 'player_seek');
      expect(args, {'seconds': 12});
    });
  });

  testWidgets('a link sent to the running app starts the harmony', (
    tester,
  ) async {
    final output = SilentToneOutput();
    await tester.pumpWidget(
      LowEndApp(toneOutput: output, micInput: FakeMicInput()),
    );
    await tester.pumpAndSettle();

    await tester.binding.handlePushRoute('/harmony_play?note=E');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(output.frequencies.single, closeTo(164.81, 0.1)); // E3
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    // It opens the Harmony tab, with the key lit.
    expect(find.bySemanticsLabel('Stop E'), findsOneWidget);

    await tester.binding.handlePushRoute('/open_section?section=harmony');
    await tester.pump(const Duration(milliseconds: 300));
    final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
    expect(scope.navigation.section, AppSection.harmony);
  });
}
