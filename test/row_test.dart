import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/app/theme.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/metronome/time_signature.dart';
import 'package:low_end/widgets/reference_pitch_row.dart';
import 'package:low_end/widgets/row_controls.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'material_ui_finders.dart';

Future<AudioScope> _pump(WidgetTester tester, AppSettings settings) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    LowEndApp(
      toneOutput: SilentToneOutput(),
      clickOutput: SilentClickOutput(),
      micInput: FakeMicInput(),
      settings: settings,
    ),
  );
  await tester.pumpAndSettle();
  return AudioScope.of(tester.element(find.byType(HomeShell)));
}

void main() {
  group('the metronome comes back as it was left', () {
    test('tempo and time signature are saved and loaded', () async {
      SharedPreferences.setMockInitialValues({});
      final first = await AppSettings.load();
      first.rememberMetronome(bpm: 132, signature: TimeSignature.sixEight);
      // Written by the time the next launch reads them.
      await Future<void>.delayed(Duration.zero);
      final second = await AppSettings.load();
      expect(second.metronomeBpm, 132);
      expect(second.metronomeSignature, TimeSignature.sixEight);
    });

    test('unreadable values fall back, and the tempo stays in range', () async {
      SharedPreferences.setMockInitialValues({
        'metronome_bpm': 9999,
        'time_signature': '13/16',
      });
      final s = await AppSettings.load();
      expect(s.metronomeSignature, TimeSignature.fourFour);
      expect(s.metronomeBpm, 250);
      SharedPreferences.setMockInitialValues({'metronome_bpm': 'fast'});
      expect((await AppSettings.load()).metronomeBpm, 80);
    });

    testWidgets('the app opens with them and keeps what changes', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'section': 'metronome',
        'metronome_bpm': 96,
        'time_signature': '3/4',
      });
      final settings = await AppSettings.load();
      final scope = await _pump(tester, settings);
      expect(scope.metronome.bpm, 96);
      expect(scope.metronome.signature, TimeSignature.threeFour);
      expect(find.text('96'), findsOneWidget);

      scope.metronome.setBpm(140);
      scope.metronome.setSignature(TimeSignature.fiveFour);
      expect(settings.metronomeBpm, 140);
      expect(settings.metronomeSignature, TimeSignature.fiveFour);
    });
  });

  testWidgets('the metronome row has the pieces of the harmony row', (
    tester,
  ) async {
    final scope = await _pump(
      tester,
      AppSettings()..rememberSection(AppSection.metronome),
    );
    // The time signature is a field with its name on the border, like the
    // tuner's instrument, and a screen reader announces the name too.
    final semantics = tester.ensureSemantics();
    expect(find.text('Time signature'), findsOneWidget);
    expect(find.bySemanticsLabel('Time signature'), findsOneWidget);
    semantics.dispose();
    final frame = tester.widget<AppBar>(find.byKey(const Key('appFrame')));
    final colors = LowEndTheme.dark.extension<LowEndColors>()!;
    expect(frame.backgroundColor, colors.navigationBackground);
    expect(frame.foregroundColor, colors.navigationInk);
    expect(frame.toolbarHeight, 2.0);
    expect(
      tester.getRect(find.tooltip('Settings')).top,
      greaterThanOrEqualTo(
        tester.getRect(find.byKey(const Key('appFrame'))).bottom,
      ),
    );
    final settingsRect = tester.getRect(find.tooltip('Settings'));
    expect(settingsRect.height, greaterThanOrEqualTo(48));
    expect(settingsRect.width, greaterThanOrEqualTo(48));
    expect(find.text('4/4'), findsOneWidget);
    expect(find.text('TAP'), findsOneWidget);
    // − and + have no tooltip, which a hold would open: holding them runs
    // the tempo. A screen reader still names them.
    expect(find.tooltip('Faster'), findsNothing);
    expect(find.tooltip('Slower'), findsNothing);
    final names = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Faster'), findsOneWidget);
    expect(find.bySemanticsLabel('Slower'), findsOneWidget);
    names.dispose();
    // The tempo is typed in Harmony's field: here the scale, − and + do.
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    // TAP in the middle, under the mark of the scale.
    final row = tester.getRect(find.byKey(const Key('metronomeTempoScale')));
    Finder chip(Finder inside) =>
        find.ancestor(of: inside, matching: find.byType(FilledButton));
    final tap = tester.getRect(chip(find.text('TAP')));
    final minus = tester.getRect(chip(find.byIcon(Icons.remove)));
    final plus = tester.getRect(chip(find.byIcon(Icons.add)));
    expect(tap.center.dx, closeTo(row.center.dx, 0.5));
    expect(minus.width, closeTo(plus.width, 0.5));
    expect(minus.right, lessThan(tap.left));
    expect(plus.left, greaterThan(tap.right));
    expect(scope.metronome.bpm, 80);
  });

  group('the reference A on the tuner', () {
    Finder field() => find.descendant(
      of: find.byType(ReferencePitchRow),
      matching: find.byType(LabeledField),
    );

    Future<AudioScope> openTuner(WidgetTester tester) async {
      final scope = await _pump(tester, AppSettings());
      await tester.tap(find.tooltip('Tuner'));
      await tester.pumpAndSettle();
      return scope;
    }

    testWidgets('− sits beside +, at the right end, after the fork', (
      tester,
    ) async {
      // A thumb on − must not cover the pitch it changes (Luigi, 28/12):
      // the field, the fork, then − and + side by side.
      await openTuner(tester);
      Rect button(IconData icon) => tester.getRect(
        find.descendant(
          of: find.byType(ReferencePitchRow),
          matching: find.widgetWithIcon(FilledButton, icon),
        ),
      );
      final pitch = tester.getRect(field());
      final fork = tester.getRect(find.byKey(const Key('tuningFork')));
      final minus = button(Icons.remove);
      final plus = button(Icons.add);
      expect(pitch.right, lessThan(fork.left));
      expect(fork.right, lessThan(minus.left));
      expect(minus.right, lessThan(plus.left));
      expect(plus.left - minus.right, closeTo(rowGap, 0.5));
      expect(minus.width, closeTo(plus.width, 0.5));
    });

    testWidgets('− and + step through the pitches, up to their ends', (
      tester,
    ) async {
      final scope = await openTuner(tester);
      expect(scope.settings.a4, 440);
      await tester.tap(find.bySemanticsLabel('Raise the reference A'));
      await tester.pump();
      expect(scope.settings.a4, 441);
      await tester.tap(find.bySemanticsLabel('Lower the reference A'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Lower the reference A'));
      await tester.pump();
      expect(scope.settings.a4, 439);
      expect(find.text('439 Hz'), findsWidgets);

      scope.settings.setReferencePitch(415);
      await tester.pump();
      // At the lowest, − is dimmed and does nothing; + still works.
      final lower = find.widgetWithIcon(FilledButton, Icons.remove);
      expect(tester.widget<FilledButton>(lower).onPressed, isNull);
      scope.settings.setReferencePitch(445);
      await tester.pump();
      final higher = find.widgetWithIcon(FilledButton, Icons.add);
      expect(tester.widget<FilledButton>(higher).onPressed, isNull);
      expect(tester.widget<FilledButton>(lower).onPressed, isNotNull);
    });

    testWidgets('− and + move one hertz at a time, also between standards', (
      tester,
    ) async {
      final scope = await openTuner(tester);
      scope.settings.setReferencePitch(432);
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Raise the reference A'));
      await tester.pump();
      expect(scope.settings.a4, 433);
      scope.settings.setReferencePitch(430);
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Lower the reference A'));
      await tester.pump();
      expect(scope.settings.a4, 429);
    });

    testWidgets('− and + run while held, then by fives, and stop at the ends', (
      tester,
    ) async {
      final scope = await openTuner(tester);
      final settings = scope.settings;
      final seen = <double>[];
      settings.addListener(() => seen.add(settings.a4));
      final hold = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('Lower the reference A')),
      );
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await hold.up();
      await tester.pump();
      // By ones first, then on the multiples of 5, down to the lowest.
      expect(seen.take(3), [439, 438, 437]);
      expect(seen.skip(seen.length - 3), [425, 420, 415]);
      // Letting go is not one more step, and nothing runs on.
      await tester.pump(const Duration(seconds: 1));
      expect(settings.a4, 415);

      settings.setReferencePitch(440);
      await tester.pump();
      final up = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('Raise the reference A')),
      );
      await tester.pump(const Duration(milliseconds: 510));
      await up.up();
      await tester.pump(const Duration(seconds: 1));
      expect(settings.a4, 441);
    });

    testWidgets('the field also takes a typed pitch, kept in range', (
      tester,
    ) async {
      final scope = await openTuner(tester);
      await tester.tap(field());
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('pitchField')), '437');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(scope.settings.a4, 437);

      await tester.tap(field());
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('pitchField')), '999');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(scope.settings.a4, 445);

      await tester.tap(field());
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('pitchField')), '');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(scope.settings.a4, 445);
    });

    testWidgets('the field offers the four standard pitches', (tester) async {
      final scope = await openTuner(tester);
      await tester.tap(field());
      await tester.pumpAndSettle();
      for (final hz in ['415', '432', '440', '442']) {
        expect(find.text('$hz Hz'), findsWidgets);
      }
      await tester.tap(find.text('432 Hz').last);
      await tester.pumpAndSettle();
      expect(scope.settings.a4, 432);
    });
  });

  testWidgets('the circle writes the chord out, not "II of C"', (tester) async {
    final scope = await _pump(tester, AppSettings());
    await tester.tap(find.tooltip('Harmony').last);
    await tester.pumpAndSettle();
    scope.harmony
      ..setProgression(Progression.twoFiveOne)
      ..setVoicing(HarmonyVoicing.progression);
    await tester.pump();
    await tester.tap(find.text('C').first);
    await tester.pump();
    // II–V–I in C starts on Dm7: D F A C.
    expect(find.text('D F A C'), findsOneWidget);
    expect(find.textContaining(' of C'), findsNothing);
    scope.harmony.stop();
  });

  testWidgets('the instrument field is as tall as the reference A under it', (
    tester,
  ) async {
    await _pump(tester, AppSettings());
    await tester.tap(find.tooltip('Tuner'));
    await tester.pumpAndSettle();
    final instrument = tester.getSize(find.byKey(const Key('instrumentMenu')));
    final reference = tester.getSize(
      find.descendant(
        of: find.byType(ReferencePitchRow),
        matching: find.byType(LabeledField),
      ),
    );
    expect(instrument.height, reference.height);
  });
}
