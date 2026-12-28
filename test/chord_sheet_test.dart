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
import 'package:low_end/features/songs/example_song.dart';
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
    expect(find.byKey(ChordSheet.arrowKey), findsOneWidget);
    // The row keeps its arrows.
    expect(find.tooltip('Later bars'), findsOneWidget);
    await tester.tap(find.byKey(ChordSheet.arrowKey));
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
    await tester.tap(find.byKey(ChordSheet.arrowKey));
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
    await tester.tap(find.byKey(ChordSheet.arrowKey));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('harmony_all_bars'), isTrue);
  });

  // The common phones: 360 × 800 and 393 × 852 dp, with their system bars.
  for (final size in const [Size(945, 2100), Size(1031.625, 2236.5)]) {
    testWidgets('a blues fits whole at ${size / 2.625}, its arrow over the '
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
      final sheet = tester.getRect(find.byKey(ChordSheet.sheetKey));
      final arrow = tester.getRect(find.byKey(ChordSheet.arrowKey));
      expect(arrow.center.dx, moreOrLessEquals(sheet.center.dx));
      expect(arrow.top, moreOrLessEquals(sheet.top));
      expect(arrow.width, greaterThanOrEqualTo(48));
      expect(arrow.height, greaterThanOrEqualTo(48));
      for (final bar in [0, 11]) {
        final cell = tester.getRect(inSheet(find.byKey(ChordRow.barKey(bar))));
        expect(cell.height, greaterThanOrEqualTo(48));
        expect(cell.top, greaterThan(arrow.center.dy + 12));
        expect(cell.bottom, lessThanOrEqualTo(sheet.bottom));
      }
    });
  }

  testWidgets('dragged from the row, its line rises with the finger and the '
      'others follow; let go early, it falls back', (tester) async {
    final (scope, settings) = await open(tester);
    scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setGiro(Progression.blues.giro)
      ..setStartBar(5);
    await tester.pumpAndSettle();
    Finder bar(int n) => find.byKey(ChordRow.barKey(n));
    Finder opened(int n) => inSheet(bar(n));
    final row = tester.getRect(bar(5));
    final arrow = tester.getRect(find.byKey(ChordSheet.arrowKey));
    var finger = await tester.startGesture(row.center);
    await finger.moveBy(const Offset(0, -20));
    await tester.pump();
    // Where it was, just risen: nothing vanished, nothing jumped.
    expect(
      (tester.getRect(opened(5)).center - row.center).distance,
      lessThan(12),
    );
    expect(
      tester.getRect(find.byKey(ChordSheet.arrowKey)).top,
      moreOrLessEquals(arrow.top - 20, epsilon: 0.5),
    );
    await finger.moveBy(const Offset(0, -30));
    await tester.pump();
    expect(
      tester.getRect(find.byKey(ChordSheet.arrowKey)).top,
      moreOrLessEquals(arrow.top - 50, epsilon: 0.5),
    );
    final lines = [
      for (final n in [1, 5, 9]) tester.getRect(opened(n)),
    ];
    expect(lines[0].bottom, lessThan(lines[1].top));
    expect(lines[1].bottom, lessThan(lines[2].top));
    // Held a moment, not thrown.
    await tester.pump(const Duration(milliseconds: 300));
    await finger.moveBy(Offset.zero, timeStamp: const Duration(seconds: 1));
    await finger.up(timeStamp: const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(settings.allBars, isFalse);
    expect(find.byKey(ChordSheet.sheetKey), findsNothing);
    expect(tester.getRect(bar(5)), row);
    // The touch chose no bar and started nothing.
    expect(scope.harmony.music.startBar, 5);
    expect(scope.harmony.isPlaying, isFalse);
    // Thrown, it opens; thrown back from anywhere on it, it closes.
    await tester.fling(
      find.byKey(ChordSheet.arrowKey),
      const Offset(0, -60),
      900,
    );
    await tester.pumpAndSettle();
    expect(settings.allBars, isTrue);
    expect(opened(11).hitTestable(), findsOneWidget);
    await tester.fling(opened(6), const Offset(0, 60), 900);
    await tester.pumpAndSettle();
    expect(settings.allBars, isFalse);
    expect(tester.getRect(bar(5)), row);
    finger = await tester.startGesture(row.center);
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('the line looked at with the arrows is the one that rises', (
    tester,
  ) async {
    final (scope, _) = await open(tester);
    scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setGiro(Progression.blues.giro);
    await tester.pumpAndSettle();
    await tester.tap(find.tooltip('Later bars'));
    await tester.pumpAndSettle();
    final row = tester.getRect(find.byKey(ChordRow.barKey(4)));
    await tester.tap(find.byKey(ChordSheet.arrowKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final cell = tester.getRect(inSheet(find.byKey(ChordRow.barKey(4))));
    expect((cell.center - row.center).distance, lessThan(12));
    await tester.pumpAndSettle();
  });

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
      ..setGiro(Progression.rhythmChanges.giro);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ChordSheet.arrowKey));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    settings.setAllBars(true);
    await tester.pump(const Duration(milliseconds: 50));
    scope.harmony.setStartBar(7);
    await tester.pumpAndSettle();
    expect(
      inSheet(find.byKey(ChordRow.barKey(7))).hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('a progression that fits in the middle of a drag takes the '
      'drawer away, and it comes back as it was kept', (tester) async {
    final (scope, _) = await open(tester);
    scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setGiro(Progression.blues.giro);
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(
      tester.getCenter(find.byKey(ChordSheet.arrowKey)),
    );
    await finger.moveBy(const Offset(0, -40));
    await tester.pump();
    expect(find.byKey(ChordSheet.sheetKey), findsOneWidget);
    scope.harmony.setGiro(Progression.values.first.giro);
    await tester.pumpAndSettle();
    expect(find.byKey(ChordSheet.sheetKey), findsNothing);
    await finger.up();
    scope.harmony.setGiro(Progression.blues.giro);
    await tester.pumpAndSettle();
    expect(find.byKey(ChordSheet.sheetKey), findsNothing);
    expect(find.byKey(ChordSheet.arrowKey), findsOneWidget);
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
    expect(find.byKey(ChordSheet.arrowKey), findsNothing);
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

  testWidgets('playing, the line after the one heard is always in sight, and '
      'the lines move only when it would not be', (tester) async {
    // A small phone (360 × 640 dp): fewer lines fit than Rhythm changes has.
    final (scope, _) = await open(
      tester,
      size: const Size(945, 1680),
      prefs: {'harmony_all_bars': true},
    );
    final harmony = scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setGiro(Progression.rhythmChanges.giro);
    await tester.pumpAndSettle();
    final perLine = ChordRow.barsPerLine(harmony.music.giro);
    final scroll = tester.state<ScrollableState>(
      find.descendant(
        of: find.byKey(ChordSheet.sheetKey),
        matching: find.byType(Scrollable),
      ),
    );
    Future<double> playAt(int bar) async {
      harmony.goToBar(bar);
      if (!harmony.isPlaying) await harmony.tapNote(10);
      for (var i = 0; i < 30 && harmony.step != bar; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      return scroll.position.pixels;
    }

    final first = await playAt(0);
    // The first line and the next are in sight: nothing moved.
    expect(first, 0);
    expect(
      inSheet(find.byKey(ChordRow.barKey(perLine))).hitTestable(),
      findsOneWidget,
    );
    // Wherever it plays, the bar heard and the first bar of the next line
    // can be seen.
    for (final line in [1, 2, 3, 4]) {
      final bar = line * perLine;
      if (bar + perLine >= harmony.music.giro.length) break;
      await playAt(bar);
      expect(
        inSheet(find.byKey(ChordRow.barKey(bar))).hitTestable(),
        findsOneWidget,
      );
      expect(
        inSheet(find.byKey(ChordRow.barKey(bar + perLine))).hitTestable(),
        findsOneWidget,
      );
    }
    await harmony.stop();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'open, it stays open when the key or the style changes, and a song '
    'chosen starts with it closed',
    (tester) async {
      final (scope, settings) = await open(
        tester,
        prefs: {'harmony_all_bars': true},
      );
      final harmony = scope.harmony
        ..setVoicing(HarmonyVoicing.progression)
        ..setGiro(Progression.blues.giro);
      await tester.pumpAndSettle();
      settings.setAllBars(true);
      await tester.pumpAndSettle();
      expect(settings.allBars, isTrue);
      harmony
        ..setPitchClass(7)
        ..setStyle(HarmonyStyle.values.last);
      await tester.pumpAndSettle();
      expect(settings.allBars, isTrue);
      applySong(
        exampleSongs.firstWhere((s) => s.progression == Progression.jazzBlues),
        harmony: harmony,
        metronome: scope.metronome,
        songs: scope.songs,
        settings: settings,
      );
      await tester.pumpAndSettle();
      expect(settings.allBars, isFalse);
      expect(find.byKey(ChordSheet.sheetKey), findsNothing);
    },
  );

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
    expect(find.byKey(ChordSheet.arrowKey), findsNothing);
    expect(find.byKey(ChordSheet.sheetKey), findsNothing);
    expect(find.tooltip('Later bars'), findsOneWidget);
  });
}
