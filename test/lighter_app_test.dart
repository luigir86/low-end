// What keeps the app light without taking anything away: drawings at the pace
// of what moves, settings written once the finger rests; and the lights that
// keep to the sound when it moves to other headphones.

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/pitch.dart';
import 'package:low_end/audio/sound_clock.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/track_files.dart';
import 'package:low_end/audio/track_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_names.dart';
import 'package:low_end/features/player/player_controller.dart';
import 'package:low_end/features/player/player_pace.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AudioScope> _open(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'seen_guide': true});
  await tester.pumpWidget(
    LowEndApp(
      key: UniqueKey(),
      toneOutput: SilentToneOutput(),
      clickOutput: SilentClickOutput(),
      pianoOutput: SilentPianoOutput(),
      micInput: FakeMicInput(),
      settings: await AppSettings.load(),
      trackOutput: SilentTrackOutput(length: const Duration(minutes: 4)),
      trackFiles: FakeTrackFiles(
        next: const TrackRef(uri: 'content://r', name: 'Song.mp3'),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return AudioScope.of(tester.element(find.byType(HomeShell)));
}

Future<void> _show(WidgetTester tester, AppSection section) async {
  AudioScope.of(tester.element(find.byType(HomeShell))).navigation
      .open(section);
  await tester.pumpAndSettle();
}

void main() {
  group('the clock follows the sound to other headphones', () {
    const ms = Duration(milliseconds: 1);

    test('a loop that is heard: the light moves by the difference', () {
      final clock = SoundClock()
        ..heard(
          (position: ms * 1000, delay: Duration.zero),
          latency: ms * 20,
          fresh: false,
        )
        ..stop();
      final before = clock.position!;
      clock.realign(ms * 200);
      expect(before - clock.position!, ms * 180);
      clock.realign(ms * 20);
      expect(clock.position, before);
    });

    test('a loop that waits: it comes in later', () {
      final clock = SoundClock()
        ..heard(
          (position: Duration.zero, delay: ms * 5000),
          latency: Duration.zero,
          fresh: true,
        );
      final before = clock.waitLeft!;
      clock.realign(ms * 1000);
      expect(clock.waitLeft! - before, greaterThan(ms * 900));
      clock.stop();
    });
  });

  testWidgets('the track is drawn at the pace it moves', (tester) async {
    final scope = await _open(tester);
    final player = scope.player;
    await player.pick();
    await tester.pumpAndSettle();
    // Half a pixel of a 4 minute ring of 480 pixels: a quarter of a second.
    expect(
      paceOf(player, const Duration(minutes: 4), 480).inMilliseconds,
      closeTo(250, 2),
    );
    // Never past the next second, and never more often than the screen.
    expect(
      paceOf(player, const Duration(hours: 1), 480).inMilliseconds,
      lessThanOrEqualTo(1001),
    );
    expect(paceOf(player, const Duration(seconds: 1), 4000).inMilliseconds, 16);
  });

  testWidgets('A dragged is written once it rests', (tester) async {
    final scope = await _open(tester);
    final player = scope.player;
    await player.pick();
    await tester.pumpAndSettle();
    await player.place(LoopEdge.start, const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 1));
    Future<String?> kept() async =>
        (await SharedPreferences.getInstance()).getString('player');
    final before = await kept();
    for (var i = 1; i <= 20; i++) {
      player.moveEdge(LoopEdge.start, Duration(seconds: 10 + i));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(await kept(), before);
    await tester.pump(PlayerController.settleAfter);
    await tester.pump();
    final after = await kept();
    expect(after, isNot(before));

    // Sent to the background at once, it does not wait.
    player.moveEdge(LoopEdge.start, const Duration(seconds: 50));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(await kept(), isNot(after));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  });

  testWidgets('TAP counts Enter and Space, one each', (tester) async {
    final scope = await _open(tester);
    await _show(tester, AppSection.metronome);
    Focus.of(tester.element(find.text('TAP'))).requestFocus();
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(scope.metronome.bpm, 120);
    // And a touch is not counted twice.
    await tester.pump(const Duration(seconds: 5));
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('TAP'));
      await tester.pump(const Duration(milliseconds: 600));
    }
    expect(scope.metronome.bpm, 100);
  });

  test('a chord is said in words, its seventh too', () {
    String said(ChordQuality q, String note, NoteNames names) =>
        chordSpoken((root: 0, quality: q), note, names);
    expect(said(ChordQuality.dominant, 'A', NoteNames.letters), 'A 7th');
    expect(
      said(ChordQuality.major7, 'Re', NoteNames.solfege),
      'Re settima maggiore',
    );
    expect(said(ChordQuality.minor7, 'A', NoteNames.german), startsWith('a'));
  });

  testWidgets('a screen reader plays a key of the circle', (tester) async {
    final semantics = tester.ensureSemantics();
    final scope = await _open(tester);
    await _show(tester, AppSection.harmony);
    final key = find.semantics.byLabel('Play D');
    expect(key, containsSemantics(hasTapAction: true, isButton: true));
    tester.semantics.tap(key);
    await tester.pump(const Duration(milliseconds: 500));
    expect(scope.harmony.rootPitchClass, 2);
    await scope.harmony.stop();
    await tester.pumpAndSettle();
    semantics.dispose();
  });
}
