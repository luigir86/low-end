import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/chord_row.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/widgets/dial.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'material_ui_finders.dart';

/// Every bar of a long progression opened over the circle (RF-ARM-25).
void main() {
  Future<(AudioScope, AppSettings)> open(
    WidgetTester tester, {
    Size size = const Size(1080, 2400),
    Map<String, Object> prefs = const {},
    FakeViewPadding padding = FakeViewPadding.zero,
  }) async {
    SharedPreferences.setMockInitialValues({
      'seen_guide': true,
      'seen_swipe_hint': true,
      'section': 'harmony',
      ...prefs,
    });
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 2.625;
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.reset);
    final settings = await AppSettings.load();
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        micInput: FakeMicInput(),
        settings: settings,
      ),
    );
    await tester.pumpAndSettle();
    return (AudioScope.of(tester.element(find.byType(HomeShell))), settings);
  }

  Finder inSheet(Finder finder) =>
      find.descendant(of: find.byKey(ChordSheet.sheetKey), matching: finder);

  testWidgets('the arrow over the row opens every bar of a blues, under '
      'the hub, and closes them again', (tester) async {
    final (scope, settings) = await open(tester);
    final harmony = scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setGiro(Progression.blues.giro);
    await tester.pumpAndSettle();
    expect(find.byKey(ChordSheet.openKey), findsOneWidget);
    // The row keeps its arrows.
    expect(find.tooltip('Later bars'), findsOneWidget);
    await tester.tap(find.byKey(ChordSheet.openKey));
    await tester.pumpAndSettle();
    expect(settings.allBars, isTrue);
    for (var bar = 0; bar < 12; bar++) {
      expect(inSheet(find.byKey(ChordRow.barKey(bar))), findsOneWidget);
    }
    // The numbers of the lines, as in the row: 5 and 9.
    expect(inSheet(find.text('5')), findsOneWidget);
    expect(inSheet(find.text('9')), findsOneWidget);
    // The row gives way: no arrows, no bars of its own.
    expect(find.tooltip('Later bars'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(ChordRow.rowKey),
        matching: find.byKey(ChordRow.barKey(0)),
      ),
      findsNothing,
    );
    // Over the bottom of the circle, never over its hub.
    final dial = tester.getRect(find.byKey(DialLayout.dialKey));
    final hubBottom =
        dial.center.dy + dial.width / 2 * DialGeometry.hubFraction;
    final sheet = tester.getRect(find.byKey(ChordSheet.sheetKey));
    expect(sheet.top, greaterThanOrEqualTo(hubBottom));
    expect(sheet.top, lessThan(dial.bottom));
    // Its lowest line where the row's bars are.
    final row = tester.getRect(find.byKey(ChordRow.rowKey));
    expect(
      tester.getRect(inSheet(find.byKey(ChordRow.barKey(8)))).bottom,
      moreOrLessEquals(row.bottom - ChordRow.inset, epsilon: 0.5),
    );
    // A bar only chooses where it starts, as in the row.
    await tester.tap(inSheet(find.byKey(ChordRow.barKey(6))));
    await tester.pump();
    expect(harmony.music.startBar, 6);
    expect(harmony.isPlaying, isFalse);
    // Closed, the row shows the line it starts from.
    await tester.tap(find.byKey(ChordSheet.closeKey));
    await tester.pumpAndSettle();
    expect(settings.allBars, isFalse);
    expect(find.byKey(ChordSheet.sheetKey), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(ChordRow.rowKey),
        matching: find.byKey(ChordRow.barKey(6)),
      ),
      findsOneWidget,
    );
    // Kept between launches.
    await tester.tap(find.byKey(ChordSheet.openKey));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('harmony_all_bars'), isTrue);
  });

  // The common phones: 360 × 800 and 393 × 852 dp, with their system bars.
  for (final size in const [Size(945, 2100), Size(1031.625, 2236.5)]) {
    testWidgets('a blues fits whole at ${size / 2.625}, its arrow beside the '
        'first line', (tester) async {
      final (scope, _) = await open(
        tester,
        size: size,
        padding: const FakeViewPadding(top: 63, bottom: 63),
        prefs: {'harmony_all_bars': true},
      );
      scope.harmony
        ..setVoicing(HarmonyVoicing.progression)
        ..setGiro(Progression.blues.giro);
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        inSheet(find.byType(Scrollable)),
      );
      expect(scroll.position.maxScrollExtent, 0);
      final arrow = tester.getRect(find.byKey(ChordSheet.closeKey));
      final last = tester.getRect(inSheet(find.byKey(ChordRow.barKey(3))));
      expect(arrow.left, greaterThanOrEqualTo(last.right));
      expect(arrow.center.dy, moreOrLessEquals(last.center.dy, epsilon: 0.5));
      expect(arrow.width, greaterThanOrEqualTo(48));
      expect(arrow.height, greaterThanOrEqualTo(48));
    });
  }

  testWidgets('closed and opened again at once, the lines still follow', (
    tester,
  ) async {
    final (scope, settings) = await open(
      tester,
      size: const Size(945, 1680),
      prefs: {'harmony_all_bars': true},
    );
    scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setGiro(Progression.blues.giro);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ChordSheet.closeKey));
    await tester.pump(const Duration(milliseconds: 50));
    settings.setAllBars(true);
    await tester.pump(const Duration(milliseconds: 50));
    // Both are on screen, one closing and one opening.
    expect(find.byKey(ChordSheet.sheetKey), findsNWidgets(2));
    scope.harmony.setStartBar(11);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      inSheet(find.byKey(ChordRow.barKey(11))).hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('a progression that fits the row has no arrows at all', (
    tester,
  ) async {
    final (scope, _) = await open(tester, prefs: {'harmony_all_bars': true});
    scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setGiro(Progression.values.first.giro);
    await tester.pumpAndSettle();
    expect(Progression.values.first.giro.length, 4);
    expect(find.byKey(ChordSheet.openKey), findsNothing);
    expect(find.byKey(ChordSheet.sheetKey), findsNothing);
    expect(find.tooltip('Later bars'), findsNothing);
    expect(find.tooltip('Earlier bars'), findsNothing);
    // The row shows its bars, open or not.
    expect(
      find.descendant(
        of: find.byKey(ChordRow.rowKey),
        matching: find.byKey(ChordRow.barKey(0)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('opened, a song plays with the bar heard lit, and the lines '
      'scroll to it where they do not all fit', (tester) async {
    // A small phone (360 × 640 dp).
    final (scope, _) = await open(
      tester,
      size: const Size(945, 1680),
      prefs: {'harmony_all_bars': true},
    );
    final harmony = scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setGiro(Progression.rhythmChanges.giro);
    await tester.pumpAndSettle();
    expect(find.byKey(ChordSheet.sheetKey), findsOneWidget);
    final dial = tester.getRect(find.byKey(DialLayout.dialKey));
    final hubBottom =
        dial.center.dy + dial.width / 2 * DialGeometry.hubFraction;
    expect(
      tester.getRect(find.byKey(ChordSheet.sheetKey)).top,
      greaterThanOrEqualTo(hubBottom),
    );
    harmony.goToBar(7);
    await harmony.tapNote(10);
    await tester.pump(const Duration(milliseconds: 600));
    expect(harmony.step, 7);
    // The lines scroll to the bar heard.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final last = inSheet(find.byKey(ChordRow.barKey(7)));
    expect(last.hitTestable(), findsOneWidget);
    await harmony.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('in landscape the row keeps its arrows and nothing opens', (
    tester,
  ) async {
    final (scope, _) = await open(
      tester,
      size: const Size(2400, 1080),
      prefs: {'harmony_all_bars': true},
    );
    scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setGiro(Progression.blues.giro);
    await tester.pumpAndSettle();
    expect(find.byKey(ChordSheet.openKey), findsNothing);
    expect(find.byKey(ChordSheet.sheetKey), findsNothing);
    expect(find.tooltip('Later bars'), findsOneWidget);
  });
}
