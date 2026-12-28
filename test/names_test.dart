import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:material_ui/material_ui.dart';

import 'material_ui_finders.dart';

Future<void> _open(
  WidgetTester tester, {
  String language = 'en',
  Size size = const Size(1080, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    LowEndApp(
      toneOutput: SilentToneOutput(),
      pianoOutput: SilentPianoOutput(),
      micInput: FakeMicInput(),
      settings: AppSettings()..setLanguage(language),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.tooltip(language == 'en' ? 'Harmony' : 'Armonia'),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('voicingMenu')));
  await tester.pumpAndSettle();
  await tester.tap(
    find.text(language == 'en' ? 'Progression' : 'Progressione').last,
  );
  await tester.pumpAndSettle();
}

/// [name] written in the progression field.
Finder _field(String name) => find.descendant(
  of: find.byKey(const Key('progressionMenu')),
  matching: find.text(name),
);

void main() {
  testWidgets('the progression field says the song, the menu says more', (
    tester,
  ) async {
    await _open(tester);
    // Chosen, the field says only the name: the song would not fit.
    // The giro di Do comes first, and is the one chosen.
    expect(_field('’50s progression'), findsOneWidget);
    await tester.tap(find.byKey(const Key('progressionMenu')));
    await tester.pumpAndSettle();
    // The genre is a section heading, the song is under each name.
    for (final heading in ['Pop and rock', 'Blues', 'Jazz']) {
      expect(find.text(heading), findsOneWidget);
      expect(
        tester.getSemantics(find.text(heading)),
        matchesSemantics(label: heading, isHeader: true),
      );
    }
    expect(find.text('Like With or Without You'), findsOneWidget);
    // One with a common name goes by it, its numerals beside the song.
    expect(find.text('I–vi–IV–V, like Stand by Me'), findsOneWidget);
    expect(find.text('Andalusian cadence'), findsOneWidget);
    expect(find.text('i–♭VII–♭VI–V, like Hit the Road Jack'), findsOneWidget);
    expect(find.text('Mixolydian'), findsOneWidget);
    expect(
      find.text('I–♭VII–IV–I, like the ending of Hey Jude'),
      findsOneWidget,
    );
    expect(find.text('Like Sweet Home Chicago'), findsOneWidget);
    expect(find.text('Like Mr. P.C.'), findsOneWidget);
    expect(find.text('Like Tune Up'), findsOneWidget);
    // I–VI–ii–V is gone: the ii–V–I has its chords, and Rhythm changes is
    // the I Got Rhythm of the menu.
    expect(find.text('Turnaround'), findsNothing);
    expect(
      find.text('The A section of I Got Rhythm, two chords a bar'),
      findsOneWidget,
    );
    expect(find.text('Like Autumn Leaves'), findsOneWidget);
    // From the easiest to the richest.
    expect(
      tester.getTopLeft(find.text('Pop and rock')).dy,
      lessThan(tester.getTopLeft(find.text('Blues')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Blues')).dy,
      lessThan(tester.getTopLeft(find.text('Jazz')).dy),
    );
    expect(find.text('12-bar blues'), findsOneWidget);
    await tester.tap(find.text('12-bar blues'));
    await tester.pumpAndSettle();
    expect(_field('12-bar blues'), findsOneWidget);
    expect(find.textContaining('Sweet Home Chicago'), findsNothing);
  });

  testWidgets('in Italian, on a narrow phone, nothing overflows', (
    tester,
  ) async {
    await _open(tester, language: 'it', size: const Size(840, 1700));
    await tester.tap(find.byKey(const Key('progressionMenu')));
    await tester.pumpAndSettle();
    expect(find.text('I–vi–IV–V, come Stand by Me'), findsOneWidget);
    expect(
      find.text('La sezione A di I Got Rhythm, due accordi a battuta'),
      findsOneWidget,
    );
    expect(find.text('Pop e rock'), findsOneWidget);
    expect(find.text('Blues di 12 battute'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // On so small a screen the menu scrolls.
    await tester.ensureVisible(find.text('ii–V–i minore'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ii–V–i minore'));
    await tester.pumpAndSettle();
    expect(_field('ii–V–i minore'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (language, text) in [
    (
      'en',
      'Thanks to the Power Flower Orchestra of Fossano, who inspired this app and put it to the test.',
    ),
    (
      'it',
      "Grazie alla Power Flower Orchestra di Fossano, che ha ispirato e provato quest'app.",
    ),
  ]) {
    testWidgets('the settings thank the Power Flower Orchestra ($language)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        LowEndApp(
          toneOutput: SilentToneOutput(),
          micInput: FakeMicInput(),
          settings: AppSettings()..setLanguage(language),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.tooltip(language == 'en' ? 'Settings' : 'Impostazioni'),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(text), 200);
      expect(find.text(text), findsOneWidget);
    });
  }
}
