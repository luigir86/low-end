import 'dart:async';

// The tuner's tuning fork (RF-ACC-11): the reference A held for tuning by
// ear, from the end of the tuner's reference A row.

import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/screen_awake.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/app/theme.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/track_files.dart';
import 'package:low_end/audio/track_output.dart';
import 'package:low_end/features/tuner/reference_tone.dart';
import 'package:low_end/features/tuner/tuner_controller.dart';
import 'package:low_end/widgets/reference_pitch_row.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A tone output that cannot play.
class _BrokenToneOutput extends SilentToneOutput {
  @override
  Future<void> play(List<double> f, List<double> gains, double v) async =>
      throw StateError('no sound');
}

class _App {
  _App(this.tester, this.scope, this.fork, this.harmony, this.mic);

  final WidgetTester tester;
  final AudioScope scope;
  final SilentToneOutput fork;
  final SilentToneOutput harmony;
  final FakeMicInput mic;

  ReferenceTone get tone => scope.referenceTone;
  TunerController get tuner => scope.tuner;

  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> tapFork() async {
    await tester.tap(find.byKey(const Key('tuningFork')));
    await settle();
  }
}

Future<_App> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final fork = SilentToneOutput();
  final harmony = SilentToneOutput();
  final mic = FakeMicInput();
  await tester.pumpWidget(
    LowEndApp(
      toneOutput: harmony,
      referenceToneOutput: fork,
      clickOutput: SilentClickOutput(),
      micInput: mic,
      trackOutput: SilentTrackOutput(),
      trackFiles: FakeTrackFiles(),
      screenAwake: FakeScreenAwake(),
      settings: AppSettings()..rememberSection(AppSection.tuner),
    ),
  );
  await tester.pumpAndSettle();
  final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
  final app = _App(tester, scope, fork, harmony, mic);
  await app.settle();
  return app;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'seen_guide': true}));

  group('the controller', () {
    test('plays A4 at the reference A, and glides to a new one', () async {
      final out = SilentToneOutput();
      final tone = ReferenceTone(out);
      await tone.setReferencePitch(442);
      expect(out.frequencies, isEmpty, reason: 'nothing plays before start');
      await tone.start();
      expect(tone.isPlaying, isTrue);
      expect(out.frequencies, [442]);
      expect(out.volume, ReferenceTone.volume);
      await tone.setReferencePitch(438);
      expect(out.frequencies, [438]);
      await tone.toggle();
      expect(tone.isPlaying, isFalse);
      expect(out.frequencies, isEmpty);
      tone.dispose();
    });

    test('a tone that cannot play does not look lit', () async {
      final tone = ReferenceTone(_BrokenToneOutput());
      await tone.start();
      expect(tone.isPlaying, isFalse);
      tone.dispose();
    });
  });

  testWidgets('the fork sounds the A with the microphone off; the middle '
      'of the dial listens again', (tester) async {
    final app = await _open(tester);
    expect(app.tuner.isListening, isTrue);
    expect(app.mic.isCapturing, isTrue);

    await app.tapFork();
    expect(app.tone.isPlaying, isTrue);
    expect(app.fork.frequencies, [440]);
    expect(app.tuner.status, TunerStatus.idle);
    expect(app.mic.isCapturing, isFalse);
    // Harmony's own output is left alone.
    expect(app.harmony.frequencies, isEmpty);

    // − retunes it while it sounds.
    await tester.tap(find.bySemanticsLabel('Lower the reference A'));
    await app.settle();
    expect(app.fork.frequencies, [439]);

    await tester.tap(find.byKey(const Key('tunerHub')));
    await app.settle();
    expect(app.tone.isPlaying, isFalse);
    expect(app.fork.frequencies, isEmpty);
    expect(app.tuner.isListening, isTrue);

    // Touched again, it sounds; touched once more, it stops, and the tuner,
    // which was listening, listens again.
    await app.tapFork();
    await app.tapFork();
    expect(app.tone.isPlaying, isFalse);
    expect(app.tuner.isListening, isTrue);
  });

  testWidgets('stopped, the tuner listens again if it was listening', (
    tester,
  ) async {
    final app = await _open(tester);
    expect(app.tuner.isListening, isTrue);
    unawaited(app.tone.start());
    await app.settle();
    expect(app.tuner.isListening, isFalse);
    unawaited(app.tone.stop());
    await tester.pump(const Duration(milliseconds: 100));
    // The A dies away first.
    expect(app.tuner.isListening, isFalse);
    await app.settle();
    expect(app.tuner.isListening, isTrue);

    // Paused by the player, it stays so.
    unawaited(app.tuner.pause());
    await app.settle();
    unawaited(app.tone.start());
    await app.settle();
    unawaited(app.tone.stop());
    await app.settle();
    expect(app.tuner.isListening, isFalse);

    // Another sound stops the fork: the tuner stays still, and coming back
    // with nothing playing it listens.
    unawaited(app.tuner.start());
    await app.settle();
    unawaited(app.tone.start());
    await app.settle();
    unawaited(app.scope.metronome.start());
    await app.settle();
    expect(app.tone.isPlaying, isFalse);
    expect(app.tuner.isListening, isFalse);
    unawaited(app.scope.metronome.stop());
    app.scope.navigation.open(AppSection.metronome);
    await app.settle();
    app.scope.navigation.open(AppSection.tuner);
    await app.settle();
    expect(app.tuner.isListening, isTrue);
  });

  testWidgets('it plays alone: it pauses Harmony, and Harmony stops it', (
    tester,
  ) async {
    final app = await _open(tester);
    await app.scope.harmony.start();
    await app.settle();
    expect(app.scope.harmony.isPlaying, isTrue);

    await app.tapFork();
    expect(app.tone.isPlaying, isTrue);
    expect(app.scope.harmony.isPlaying, isFalse);

    await app.scope.harmony.start();
    await app.settle();
    expect(app.tone.isPlaying, isFalse);
    expect(app.fork.frequencies, isEmpty);
  });

  testWidgets('the tuner tab carries the dot of a section playing while '
      'the fork sounds', (tester) async {
    final app = await _open(tester);
    Iterable<Badge> lit() => tester
        .widgetList<Badge>(find.byType(Badge))
        .where((b) => b.isLabelVisible);
    expect(lit(), isEmpty);
    await app.tapFork();
    expect(lit(), hasLength(1));
    expect(find.bySemanticsLabel(RegExp('Tuner')), findsWidgets);
    await app.tapFork();
    expect(lit(), isEmpty);
  });

  testWidgets('sounding, the fork breathes; silent or with animations off, '
      'it runs no frames', (tester) async {
    final app = await _open(tester);
    // The tuner paused: nothing moves on the dial.
    await tester.tap(find.byKey(const Key('tunerHub')));
    await app.settle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await app.tapFork();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await app.tapFork();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isFalse);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await app.tapFork();
    await tester.pump(const Duration(milliseconds: 100));
    expect(app.tone.isPlaying, isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('it stops with the tuner leaving the screen', (tester) async {
    final app = await _open(tester);
    await app.tapFork();
    app.scope.navigation.open(AppSection.metronome);
    await app.settle();
    expect(app.tone.isPlaying, isFalse);
    expect(app.fork.frequencies, isEmpty);
  });

  testWidgets('screen readers hear what the fork is and whether it sounds', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final app = await _open(tester);
    final fork = find.bySemanticsLabel('Tuning fork, A 440 Hz');
    expect(fork, findsOneWidget);
    expect(
      tester.getSemantics(fork),
      isSemantics(isButton: true, hasToggledState: true, isToggled: false),
    );
    await app.tapFork();
    expect(
      tester.getSemantics(fork),
      isSemantics(isButton: true, hasToggledState: true, isToggled: true),
    );
    handle.dispose();
  });

  testWidgets('the actions sound and stop it, and get_state says so', (
    tester,
  ) async {
    final app = await _open(tester);
    app.scope.navigation.open(AppSection.metronome);
    await app.settle();

    final played = await app.scope.actions.call('tuner_tone_play');
    await app.settle();
    expect(played['ok'], isTrue);
    expect(app.scope.navigation.section, AppSection.tuner);
    expect(app.tone.isPlaying, isTrue);
    expect(app.tuner.isListening, isFalse);
    final state = await app.scope.actions.call('get_state');
    expect(((state['state'] as Map)['tuner'] as Map)['tone_playing'], isTrue);

    // From a link too: it only plays a sound.
    final stopped = await app.scope.actions.call('tuner_tone_stop', {}, true);
    await app.settle();
    expect(stopped['ok'], isTrue);
    expect(app.tone.isPlaying, isFalse);

    await app.scope.actions.call('tuner_tone_play');
    await app.scope.actions.call('tuner_start');
    await app.settle();
    expect(app.tone.isPlaying, isFalse);
    expect(app.tuner.isListening, isTrue);
  });

  testWidgets('the fork is a toggle at the end of the reference A row', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    for (final size in const [Size(320, 568), Size(411, 914)]) {
      final app = await _open(tester);
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      await app.settle();
      final fork = find.byKey(const Key('tuningFork'));
      final row = find.byType(ReferencePitchRow);
      expect(find.descendant(of: row, matching: fork), findsOneWidget);
      // It took the pencil's place: the field opens the same choice.
      expect(
        find.descendant(
          of: row,
          matching: find.widgetWithIcon(IconButton, Icons.edit_outlined),
        ),
        findsNothing,
      );
      final box = tester.getSize(fork);
      expect(box.width, greaterThanOrEqualTo(48), reason: '$size');
      expect(box.height, greaterThanOrEqualTo(48), reason: '$size');
      expect(tester.getRect(fork).right, lessThanOrEqualTo(size.width));

      ButtonStyle style() => tester
          .widget<FilledButton>(
            find.descendant(of: fork, matching: find.byType(FilledButton)),
          )
          .style!;
      final colors = LowEndColors.of(tester.element(fork));
      final label = find.bySemanticsLabel(RegExp('^Tuning fork, '));
      Tristate toggled() =>
          tester.getSemantics(label).flagsCollection.isToggled;

      // Told by colour, by shape and to a screen reader.
      expect(style().backgroundColor!.resolve({}), Colors.transparent);
      expect(style().side!.resolve({})!.color, colors.pressFill);
      expect(style().shapeVariant, ButtonShapeVariant.round);
      expect(toggled(), Tristate.isFalse);
      await app.tapFork();
      expect(app.tone.isPlaying, isTrue);
      expect(style().backgroundColor!.resolve({}), colors.activeFill);
      expect(style().shapeVariant, ButtonShapeVariant.square);
      expect(toggled(), Tristate.isTrue);
      await app.tapFork();
      expect(app.tone.isPlaying, isFalse);
      expect(style().shapeVariant, ButtonShapeVariant.round);
    }
    handle.dispose();
  });
}
