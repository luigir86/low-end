// Every word the app writes on its screens fits whole: no field label, value
// or button cut with an ellipsis, in every language, on a 360 dp phone, a
// 412 dp one and sideways, at the usual text size. Measured in the app's own
// font, Edwin, as on the phone. Besides the four sections at rest and the
// settings, it walks every chord, progression and style of Harmony, the
// menus and sheets, and the Player with a track, a loop, a recording and a
// take. (On a 320 dp phone a few long chord and progression names are cut in
// every language, English included: those phones are rare, and the fix there
// is a wider field, not shorter words.)

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/guide.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/app/welcome.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/take_recorder.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/track_files.dart';
import 'package:low_end/audio/track_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/harmony/harmony_key_sheets.dart';
import 'package:low_end/features/metronome/tempo_dialog.dart';
import 'package:low_end/features/player/player_controller.dart';
import 'package:low_end/features/songs/song_bars.dart';
import 'package:low_end/features/songs/song_editor.dart';
import 'package:low_end/features/songs/songs_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _song = TrackRef(uri: 'content://song', name: 'Blue Bossa.mp3');

void main() {
  setUpAll(() async {
    final edwin = FontLoader('Edwin')
      ..addFont(rootBundle.load('assets/fonts/Edwin-Roman.otf'))
      ..addFont(rootBundle.load('assets/fonts/Edwin-Bold.otf'));
    await edwin.load();
  });

  for (final lang in ['en', 'it', 'es', 'fr', 'de', 'pt']) {
    for (final size in const [Size(360, 640), Size(412, 915), Size(640, 360)]) {
      final name = '$lang ${size.width.round()}x${size.height.round()}';
      testWidgets(name, (tester) async {
        SharedPreferences.setMockInitialValues({'seen_guide': true});
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.localesTestValue = [Locale(lang)];
        tester.platformDispatcher.localeTestValue = Locale(lang);
        tester.platformDispatcher.textScaleFactorTestValue = 1;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final settings = AppSettings();
        await tester.pumpWidget(
          LowEndApp(
            toneOutput: SilentToneOutput(),
            micInput: FakeMicInput(),
            trackOutput: SilentTrackOutput(),
            trackFiles: FakeTrackFiles(),
            takeRecorder: FakeTakeRecorder(),
            settings: settings,
          ),
        );
        // A recording or a listening tuner keeps animating: a fixed number
        // of frames instead of pumpAndSettle.
        Future<void> settle() async {
          for (var i = 0; i < 12; i++) {
            await tester.pump(const Duration(milliseconds: 60));
          }
        }

        await settle();
        final shell = tester.element(find.byType(HomeShell));
        final scope = AudioScope.of(shell);
        await scope.player.open(_song);
        await settle();
        final cut = <String>[];
        void scan(String where) {
          for (final e in find.byType(RichText).evaluate()) {
            final p = e.renderObject! as RenderParagraph;
            if (p.attached && p.didExceedMaxLines) {
              cut.add(
                '$where: "${p.text.toPlainText()}" ${p.size.width.toStringAsFixed(0)}/${p.getMaxIntrinsicWidth(double.infinity).toStringAsFixed(0)}',
              );
            }
          }
        }

        Future<void> open(Future<void> Function() show, String where) async {
          final shown = show();
          await settle();
          scan(where);
          Navigator.of(shell, rootNavigator: true).pop();
          await shown;
          await settle();
        }

        Future<void> menu(String key, String where) async {
          final f = find.byKey(Key(key));
          await tester.ensureVisible(f.first);
          await settle();
          await tester.tap(f.first, warnIfMissed: false);
          await settle();
          scan(where);
          Navigator.of(shell, rootNavigator: true).pop();
          await settle();
        }

        for (final section in AppSection.values) {
          scope.navigation.open(section);
          await settle();
          scan(section.name);
        }

        // Metronome: its menus and the tempo sheet.
        scope.navigation.open(AppSection.metronome);
        await settle();
        await menu('signatureMenu', 'time signature');
        await menu('subdivisionMenu', 'subdivision');
        await open(() => showTempoDialog(shell, scope.metronome), 'tempo');

        // Harmony: every chord, progression and style, with their menus.
        scope.navigation.open(AppSection.harmony);
        await settle();
        final harmony = scope.harmony;
        await menu('voicingMenu', 'mode menu');
        harmony.setVoicing(HarmonyVoicing.chord);
        for (final q in ChordQuality.values) {
          harmony.setChord(q);
          await settle();
          scan('chord ${q.name}');
        }
        await menu('chordMenu', 'chord menu');
        harmony.setVoicing(HarmonyVoicing.progression);
        for (final p in Progression.values) {
          harmony.setProgression(p);
          await settle();
          scan('progression ${p.name}');
        }
        await menu('progressionMenu', 'progression menu');
        for (final s in HarmonyStyle.values) {
          harmony.setStyle(s);
          await settle();
          scan('style ${s.name}');
        }
        await menu('styleButton', 'style menu');
        await open(() => showKeySheet(shell), 'key sheet');
        await open(() => showSongsSheet(shell), 'songs sheet');
        // The page of a song: as it opens, with the chords of a bar, with
        // two of them, its key and its style.
        harmony.setProgression(Progression.blues);
        final page = openSongEditor(Navigator.of(shell));
        await settle();
        scan('song page');
        Future<void> touch(Key key) async {
          await tester.ensureVisible(find.byKey(key));
          await settle();
          await tester.tap(find.byKey(key));
          await settle();
        }

        await touch(SongBars.chordKey(0));
        scan('song page, chords');
        await touch(const Key('songTwoChords'));
        scan('song page, two chords');
        await touch(const Key('songBarDone'));
        await menu('songKey', 'song key');
        await menu('songStyle', 'song style');
        await menu('shareSong', 'share a song');
        Navigator.of(shell).pop();
        await page;
        await settle();

        // Tuner.
        scope.navigation.open(AppSection.tuner);
        await settle();
        await menu('instrumentMenu', 'instrument menu');

        // Player: empty, loop being marked, loop on and off, recording, take.
        scope.navigation.open(AppSection.player);
        await settle();
        await menu('playerSpeed', 'speed menu');
        await scope.player.place(LoopEdge.start, const Duration(seconds: 10));
        await settle();
        scan('player, start marked');
        await scope.player.place(LoopEdge.end, const Duration(seconds: 20));
        await settle();
        scan('player, loop on');
        await scope.player.setLooping(false);
        await settle();
        scan('player, loop off');
        await scope.recording.start();
        await settle();
        scan('player, recording');
        await scope.recording.finish();
        await settle();
        scan('player, take');
        await scope.player.close();
        await settle();
        scan('player, empty');

        await open(() => showWelcome(shell), 'welcome');
        await open(() => showGuide(shell), 'guide');

        await tester.tap(find.byIcon(Icons.settings_outlined));
        await settle();
        final list = find.byType(Scrollable).last;
        for (var i = 0; i < 40; i++) {
          scan('settings');
          await tester.drag(list, const Offset(0, -200));
          await settle();
        }
        expect(cut.toSet().toList(), isEmpty);
      });
    }
  }
}
