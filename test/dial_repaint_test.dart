import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/rendering.dart'
    show debugOnProfilePaint, debugProfilePaintsEnabled;
import 'package:flutter/widgets.dart' show debugOnRebuildDirtyWidget;
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/screen_awake.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_music.dart';
import 'package:material_ui/material_ui.dart'
    show Key, Size;
import 'package:shared_preferences/shared_preferences.dart';

/// The dial is a layer of its own (DialLayout): a hub that changes, a beat
/// of the metronome, does not repaint the three rows under it.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'seen_guide': true}));
  _harmonyPaints();
  _tunerPaints();

  testWidgets('a beat repaints the dial, not the rows', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        clickOutput: SilentClickOutput(),
        micInput: FakeMicInput(),
        screenAwake: FakeScreenAwake(),
        settings: AppSettings()..rememberSection(AppSection.metronome),
      ),
    );
    await tester.pumpAndSettle();
    final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
    scope.metronome.setBpm(120);
    await scope.metronome.start();
    await tester.pump(const Duration(milliseconds: 500));

    var paints = 0;
    debugProfilePaintsEnabled = true;
    debugOnProfilePaint = (_) => paints++;
    addTearDown(() {
      debugProfilePaintsEnabled = false;
      debugOnProfilePaint = null;
    });
    // Two seconds, four beats.
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }
    debugProfilePaintsEnabled = false;
    debugOnProfilePaint = null;
    await scope.metronome.stop();
    // About 90 with the dial on its own layer; some 370 when every beat
    // repainted the page.
    expect(paints, greaterThan(0));
    expect(paints, lessThan(180));
  });

  testWidgets('a bar of a progression does not rebuild the rows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        clickOutput: SilentClickOutput(),
        micInput: FakeMicInput(),
        screenAwake: FakeScreenAwake(),
        settings: AppSettings()..rememberSection(AppSection.harmony),
      ),
    );
    await tester.pumpAndSettle();
    final harmony = AudioScope.of(tester.element(find.byType(HomeShell)))
        .harmony;
    harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setProgression(Progression.twoFiveOne);
    await harmony.tapNote(0);
    await tester.pump(const Duration(seconds: 1));
    final rebuilt = <String>{};
    debugOnRebuildDirtyWidget = (element, _) =>
        rebuilt.add(element.widget.runtimeType.toString());
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    final step = harmony.currentChord;
    // Four bars at the metronome's tempo, at most 12 s.
    for (var i = 0; i < 120 && harmony.currentChord == step; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    debugOnRebuildDirtyWidget = null;
    expect(harmony.currentChord, isNot(step), reason: 'a bar went by');
    expect(rebuilt, contains('ChordRow'));
    expect(rebuilt, isNot(contains('LabeledField')));
    expect(rebuilt, isNot(contains('_ChordMenu')));
    await harmony.stop();
    await tester.pumpAndSettle();
  });
}

void _harmonyPaints() {
  // The ring's cross-fade and the middle are layers of their own: a chord
  // that comes in does not repaint the twelve keys around it.
  testWidgets('a chord change repaints the ring, not the keys', (tester) async {
    SharedPreferences.setMockInitialValues({'seen_guide': true});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        clickOutput: SilentClickOutput(),
        micInput: FakeMicInput(),
        screenAwake: FakeScreenAwake(),
        settings: AppSettings()..rememberSection(AppSection.harmony),
      ),
    );
    await tester.pumpAndSettle();
    final harmony = AudioScope.of(tester.element(find.byType(HomeShell)))
        .harmony;
    harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setProgression(Progression.twoFiveOne);
    await harmony.tapNote(0);
    await tester.pump(const Duration(seconds: 1));
    var paints = 0;
    debugProfilePaintsEnabled = true;
    debugOnProfilePaint = (_) => paints++;
    addTearDown(() {
      debugProfilePaintsEnabled = false;
      debugOnProfilePaint = null;
    });
    // Four seconds, two bars at the default tempo.
    for (var i = 0; i < 240; i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }
    debugProfilePaintsEnabled = false;
    debugOnProfilePaint = null;
    // About 2800 with the fade, the keys and the middle on layers of
    // their own; some 5900 when each chord repainted the whole dial.
    expect(paints, greaterThan(0));
    expect(paints, lessThan(3800));
    await harmony.stop();
    await tester.pump(const Duration(seconds: 1));
  });
}

void _tunerPaints() {
  // A reading changes the note in the middle: the rest of the dial and the
  // rows are not painted again.
  testWidgets('a tuner reading repaints the note, not the dial', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'seen_guide': true});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    // Animations off: the strobe stands still, only the readings paint.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final mic = FakeMicInput();
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        clickOutput: SilentClickOutput(),
        micInput: mic,
        screenAwake: FakeScreenAwake(),
        settings: AppSettings()..rememberSection(AppSection.tuner),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> play(double hz, int chunks) async {
      for (var chunk = 0; chunk < chunks; chunk++) {
        mic.add(
          Float64List.fromList([
            for (var i = chunk * 1600; i < (chunk + 1) * 1600; i++)
              0.3 * math.sin(2 * math.pi * hz * i / 16000),
          ]),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await play(440, 8);
    var paints = 0;
    debugProfilePaintsEnabled = true;
    debugOnProfilePaint = (_) => paints++;
    addTearDown(() {
      debugProfilePaintsEnabled = false;
      debugOnProfilePaint = null;
    });
    // Twenty readings, a little sharp, then a little flat.
    await play(441, 10);
    await play(439, 10);
    debugProfilePaintsEnabled = false;
    debugOnProfilePaint = null;
    // About 740 with the cents row and the note on layers of their own;
    // some 2100 when each reading repainted the rows and the buttons.
    expect(paints, greaterThan(0));
    expect(paints, lessThan(1100));
    await tester.tap(find.byKey(const Key('tunerHub')));
    await tester.pumpAndSettle();
  });
}
