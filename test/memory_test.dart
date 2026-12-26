import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
// The app opens as it was left: on the same section, with the harmony set as
// the player chose it, like the metronome's tempo.

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'material_ui_finders.dart';

const HarmonySetup _blues = (
  pitchClass: 6,
  voicing: HarmonyVoicing.progression,
  chordVoicing: HarmonyVoicing.root,
  chord: ChordQuality.minor,
  progression: Progression.blues,
  style: HarmonyStyle.walking,
  continuous: false,
  flats: {6},
);

/// [setup] as plain values, the black keys sorted, to compare.
List<Object> _plain(HarmonySetup? setup) => [
  setup!.pitchClass,
  setup.voicing,
  setup.chordVoicing,
  setup.chord,
  setup.progression,
  setup.style,
  setup.continuous,
  ...setup.flats.toList()..sort(),
];

Future<AudioScope> _open(
  WidgetTester tester,
  AppSettings settings, {
  SilentPianoOutput? piano,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    LowEndApp(
      toneOutput: SilentToneOutput(),
      pianoOutput: piano ?? SilentPianoOutput(),
      micInput: FakeMicInput(),
      settings: settings,
    ),
  );
  await tester.pumpAndSettle();
  return AudioScope.of(tester.element(find.byType(HomeShell)));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'seen_guide': true}));

  group('the settings keep', () {
    test('a section saved by its former name opens Harmony', () async {
      SharedPreferences.setMockInitialValues({
        'seen_guide': true,
        'section': 'drone',
      });
      expect((await AppSettings.load()).section, AppSection.harmony);
    });

    test('the harmony and the section for the next launch', () async {
      final settings = await AppSettings.load();
      expect(settings.harmony, isNull);
      expect(settings.section, AppSection.harmony);
      settings.rememberHarmony(_blues);
      settings.rememberSection(AppSection.tuner);
      await Future<void>.delayed(Duration.zero);

      final again = await AppSettings.load();
      expect(_plain(again.harmony), _plain(_blues));
      expect(again.section, AppSection.tuner);
    });

    test('values they cannot read fall back, one by one', () async {
      SharedPreferences.setMockInitialValues({
        'harmony': jsonEncode({
          'key': 2,
          'style': 'bebop',
          'progression': 7,
          'flats': ['x', 1, 14],
        }),
        'section': 'library',
      });
      final settings = await AppSettings.load();
      final harmony = settings.harmony!;
      expect(harmony.pitchClass, 2);
      expect(harmony.style, HarmonyStyle.beat);
      expect(harmony.progression, Progression.values.first);
      expect(harmony.flats, {1});
      expect(settings.section, AppSection.harmony);
    });

    test('the harmony in one key, in the songs\' words', () async {
      final settings = await AppSettings.load();
      settings.rememberHarmony(_blues);
      await Future<void>.delayed(Duration.zero);
      final prefs = await SharedPreferences.getInstance();
      final json = jsonDecode(prefs.getString('harmony')!) as Map;
      expect(json['key'], _blues.pitchClass);
      expect(json['progression'], _blues.progression.name);
      expect(json['style'], _blues.style.name);
      expect(prefs.getKeys().where((k) => k.startsWith('harmony_')), isEmpty);
    });

    test('a key it cannot read is no harmony', () async {
      SharedPreferences.setMockInitialValues({'harmony': '{"key": 3'});
      expect((await AppSettings.load()).harmony, isNull);
    });

    test('nothing for a note out of range', () async {
      SharedPreferences.setMockInitialValues({'harmony': '{"key": 14}'});
      expect((await AppSettings.load()).harmony, isNull);
    });
  });

  group('the app opens as it was left', () {
    testWidgets('the first time on the harmony, on a '
        'progression, a chord on every beat', (tester) async {
      final scope = await _open(tester, await AppSettings.load());
      expect(scope.navigation.section, AppSection.harmony);
      expect(scope.harmony.music.voicing, HarmonyVoicing.progression);
      expect(scope.harmony.music.progression, Progression.oneSixFourFive);
      expect(scope.harmony.music.note.pitchClass, 9);
      // Chord, from there, is a chord and not the note alone.
      expect(scope.harmony.music.chordVoicing, HarmonyVoicing.chord);
      expect(scope.harmony.style, HarmonyStyle.beat);
      expect(scope.harmony.isPlaying, isFalse);
    });

    testWidgets('on the harmony, as it was, silent and ready', (tester) async {
      final first = await AppSettings.load();
      first.rememberHarmony(_blues);
      first.rememberSection(AppSection.harmony);
      await tester.pump();

      final piano = SilentPianoOutput();
      final scope = await _open(tester, await AppSettings.load(), piano: piano);
      expect(scope.navigation.section, AppSection.harmony);
      final pages = tester.widget<PageView>(find.byType(PageView));
      expect(pages.controller!.page, AppSection.harmony.index);
      expect(_plain(scope.harmony.setup), _plain(_blues));
      expect(scope.harmony.isPlaying, isFalse);
      // Got ready for the touch a moment after the first frames
      // (RNF-AVV-01), the double bass with it: the blues is walking.
      expect(piano.prepared, isNull);
      await tester.pump(LowEndApp.prepareAfterLaunch);
      expect(piano.prepared, isNotNull);
      expect(piano.preparedBass, isTrue);
      expect(piano.chords, isNull);
    });

    testWidgets('on the harmony, the double bass only for a walking bass', (
      tester,
    ) async {
      final first = await AppSettings.load();
      first.rememberHarmony((
        pitchClass: _blues.pitchClass,
        voicing: _blues.voicing,
        chordVoicing: _blues.chordVoicing,
        chord: _blues.chord,
        progression: _blues.progression,
        style: HarmonyStyle.beat,
        continuous: _blues.continuous,
        flats: _blues.flats,
      ));
      first.rememberSection(AppSection.harmony);
      await tester.pump();

      final piano = SilentPianoOutput();
      await _open(tester, await AppSettings.load(), piano: piano);
      await tester.pump(LowEndApp.prepareAfterLaunch);
      expect(piano.prepared, isNotNull);
      // Not read ahead any more: 90 files, on the screen's thread.
      expect(piano.preparedBass, isFalse);
    });

    testWidgets('what the player changes is kept', (tester) async {
      final settings = await AppSettings.load();
      final scope = await _open(tester, settings);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.tooltip('Tuner'),
        ),
      );
      await tester.pumpAndSettle();
      scope.harmony.setStyle(HarmonyStyle.arpeggio);
      scope.harmony.setPitchClass(3);
      await tester.pump();

      final again = await AppSettings.load();
      expect(again.section, AppSection.tuner);
      expect(again.harmony!.style, HarmonyStyle.arpeggio);
      expect(again.harmony!.pitchClass, 3);
    });
  });

  group('getting the piano ready', () {
    test('leaves the double bass until the walking bass is chosen', () async {
      final piano = SilentPianoOutput();
      final harmony = HarmonyController(SilentToneOutput(), piano: piano);
      harmony.setVoicing(HarmonyVoicing.chord);
      harmony.preparePiano();
      await Future<void>.delayed(Duration.zero);
      expect(piano.preparedBass, isFalse);
      harmony.dispose();
    });

    test('mixes the loop a touch would play, before the touch', () async {
      final piano = SilentPianoOutput();
      final harmony = HarmonyController(SilentToneOutput(), piano: piano);
      harmony.setVoicing(HarmonyVoicing.chord);
      harmony.setStyle(HarmonyStyle.walking);
      harmony.preparePiano();
      await Future<void>.delayed(Duration.zero);
      expect(piano.prerendered, piano.prepared);
      expect(piano.prerenderedStyle, PianoStyle.walking);
      harmony.dispose();
    });

    test('mixes it again once the player stops changing it', () async {
      final piano = SilentPianoOutput();
      final harmony = HarmonyController(SilentToneOutput(), piano: piano);
      harmony.setVoicing(HarmonyVoicing.chord);
      harmony.preparePiano();
      await Future<void>.delayed(Duration.zero);
      final first = piano.prerendered;
      harmony.setPitchClass(2);
      harmony.setPitchClass(4);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(piano.prerendered, first);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(piano.prerendered!.first.first % 12, 4);
      harmony.dispose();
    });
  });
}
