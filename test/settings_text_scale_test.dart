import 'package:flutter/rendering.dart' show RenderFittedBox, RenderParagraph;
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:material_ui/material_ui.dart';

import 'material_ui_finders.dart';

/// With the phone's text enlarged, the menu fields of the Settings go under
/// their names and take the whole width, so that their values are not cut;
/// at the normal size they stay beside them.
void main() {
  const tooltips = {
    'en': 'Settings',
    'it': 'Impostazioni',
    'es': 'Ajustes',
    'fr': 'Paramètres',
    'de': 'Einstellungen',
    'pt': 'Configurações',
  };
  const keys = [
    'languageMenu',
    'noteNamesMenu',
    'octaveNumberingMenu',
    'referencePitchMenu',
    'inTuneZoneMenu',
    'circleLayoutMenu',
  ];
  setUpAll(() async {
    // The app's own font, as on the phone: the words are measured in it.
    final edwin = FontLoader('Edwin')
      ..addFont(rootBundle.load('assets/fonts/Edwin-Roman.otf'))
      ..addFont(rootBundle.load('assets/fonts/Edwin-Bold.otf'));
    await edwin.load();
  });
  for (final scale in [1.0, 1.3, 2.0]) {
    for (final entry in tooltips.entries) {
      testWidgets('settings at ${scale}x in ${entry.key}', (tester) async {
        // A narrow phone: 360 dp wide.
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        tester.platformDispatcher.localesTestValue = [Locale(entry.key)];
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.pumpWidget(
          LowEndApp(toneOutput: SilentToneOutput(), micInput: FakeMicInput()),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.tooltip(entry.value));
        await tester.pumpAndSettle();
        for (final key in keys) {
          final field = find.byKey(Key(key));
          await tester.scrollUntilVisible(
            field,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          final width = tester.getSize(field).width;
          if (scale > 1.15) {
            expect(width, greaterThan(300), reason: '$key at ${scale}x');
          } else {
            expect(width, lessThan(240), reason: '$key at ${scale}x');
          }
          if (scale == 1.0) {
            // At the normal size on a narrow phone, no name breaks inside a
            // word and no value is shrunk to fit its field more than a little.
            final tile = find
                .ancestor(
                  of: field,
                  matching: find.byWidgetPredicate(
                    (w) => '${w.runtimeType}'.startsWith('_MenuTile'),
                  ),
                )
                .first;
            final title = find
                .descendant(of: tile, matching: find.byType(ListTile))
                .first;
            for (final paragraph in tester.renderObjectList<RenderParagraph>(
              find.descendant(of: title, matching: find.byType(RichText)),
            )) {
              final text = paragraph.text.toPlainText();
              final painter = TextPainter(
                text: paragraph.text,
                textDirection: TextDirection.ltr,
                textScaler: paragraph.textScaler,
              )..layout(maxWidth: paragraph.size.width);
              final lines = painter.computeLineMetrics().length;
              painter.dispose();
              expect(
                lines,
                lessThanOrEqualTo(text.split(RegExp('[ -]')).length),
                reason: '"$text" breaks inside a word',
              );
            }
            for (final box in tester.renderObjectList<RenderFittedBox>(
              find.descendant(of: field, matching: find.byType(FittedBox)),
            )) {
              final child = box.child! as RenderBox;
              expect(
                child.size.width,
                // "Wissenschaftlich" loses 3%, which nobody sees.
                lessThanOrEqualTo(box.size.width * 1.04),
                reason: '$key: its value is shrunk',
              );
            }
          }
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
