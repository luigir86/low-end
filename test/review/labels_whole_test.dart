// Every word the app writes on its screens fits whole: no field label, value
// or button cut with an ellipsis, in every language, on a 360 dp phone, a
// 412 dp one and sideways, at the usual text size. Measured in the app's own
// font, Edwin, as on the phone. (On a 320 dp phone a few long field labels,
// such as the reference A, are cut: those phones are rare.)

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/track_files.dart';
import 'package:low_end/audio/track_output.dart';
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
            settings: settings,
          ),
        );
        await tester.pumpAndSettle();
        final shell = tester.element(find.byType(HomeShell));
        await AudioScope.of(shell).player.open(_song);
        await tester.pumpAndSettle();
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

        for (final section in AppSection.values) {
          AudioScope.of(shell).navigation.open(section);
          await tester.pumpAndSettle();
          scan(section.name);
        }
        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();
        final list = find.byType(Scrollable).last;
        for (var i = 0; i < 40; i++) {
          scan('settings');
          await tester.drag(list, const Offset(0, -200));
          await tester.pumpAndSettle();
        }
        expect(cut.toSet().toList(), isEmpty);
      });
    }
  }
}
