import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
import 'package:low_end/widgets/dial.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// With large text on a small phone, no word under the dials is cut short
/// with "…": they shrink to fit instead (docs/style.md), in every language.
void main() {
  setUpAll(() async {
    final edwin = FontLoader('Edwin')
      ..addFont(rootBundle.load('assets/fonts/Edwin-Roman.otf'));
    await edwin.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({'seen_guide': true}));
  _harmonyCentre();

  for (final language in ['en', 'it', 'es', 'fr', 'de', 'pt']) {
    for (final section in AppSection.values) {
      testWidgets('$language, ${section.name}: nothing cut short', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        tester.platformDispatcher.localesTestValue = [Locale(language)];
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.pumpWidget(
          LowEndApp(
            toneOutput: SilentToneOutput(),
            clickOutput: SilentClickOutput(),
            micInput: FakeMicInput(),
            settings: AppSettings()..rememberSection(section),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        final cut = <String>[];
        final page = find.byType(DialLayout).hitTestable();
        for (final e
            in find
                .descendant(of: page.first, matching: find.byType(RichText))
                .evaluate()) {
          final p = e.renderObject! as RenderParagraph;
          if (p.didExceedMaxLines) cut.add(p.text.toPlainText());
        }
        expect(cut, isEmpty);
      });
    }
  }
}

void _harmonyCentre() {
  // The lines in the middle of Harmony stay whole lines (RF-ARM-18), at rest
  // and playing: the centre shrinks as a whole instead.
  for (final language in ['en', 'it', 'es', 'fr', 'de', 'pt']) {
    for (final playing in [false, true]) {
      testWidgets('$language: the giro in the middle on one line, '
          '${playing ? 'playing' : 'at rest'}', (tester) async {
        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        tester.platformDispatcher.localesTestValue = [Locale(language)];
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.pumpWidget(
          LowEndApp(
            toneOutput: SilentToneOutput(),
            clickOutput: SilentClickOutput(),
            micInput: FakeMicInput(),
            screenAwake: FakeScreenAwake(),
            settings: AppSettings()..rememberSection(AppSection.harmony),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        final harmony = AudioScope.of(tester.element(find.byType(HomeShell)))
            .harmony;
        harmony
          ..setVoicing(HarmonyVoicing.progression)
          ..setProgression(Progression.oneSixFourFive);
        if (playing) await harmony.tapNote(0);
        await tester.pump(const Duration(seconds: 1));
        final dial = find.byKey(DialLayout.dialKey).hitTestable();
        for (final e
            in find
                .descendant(of: dial, matching: find.byType(RichText))
                .evaluate()) {
          final p = e.renderObject! as RenderParagraph;
          final line = p.getFullHeightForCaret(const TextPosition(offset: 0));
          expect(
            p.size.height,
            lessThan(line * 1.5),
            reason: '"${p.text.toPlainText()}" breaks',
          );
        }
        if (playing) await harmony.stop();
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }
}
