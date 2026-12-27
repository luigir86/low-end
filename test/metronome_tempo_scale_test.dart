import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/metronome/metronome_controller.dart';
import 'package:low_end/features/metronome/tempo_scale.dart';
import 'package:low_end/features/metronome/time_signature.dart';
import 'package:low_end/widgets/dial.dart';
import 'package:material_ui/material_ui.dart';

final _scale = find.byKey(const Key('metronomeTempoScale'));

Future<AudioScope> _open(
  WidgetTester tester, {
  bool landscape = false,
  bool locked = false,
  Size? size,
  double scale = 1,
}) async {
  tester.view.physicalSize =
      size ?? (landscape ? const Size(915, 412) : const Size(412, 915));
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final settings = AppSettings()..rememberSection(AppSection.metronome);
  settings.setGesturesLocked(locked);
  await tester.pumpWidget(
    LowEndApp(
      settings: settings,
      toneOutput: SilentToneOutput(),
      clickOutput: SilentClickOutput(),
      micInput: FakeMicInput(),
    ),
  );
  await tester.pumpAndSettle();
  return AudioScope.of(tester.element(find.byType(HomeShell)));
}

/// Drags the scale so that it slides by [bpm] tempos (up: to the left), and
/// lets it go without a throw.
Future<void> _slide(WidgetTester tester, int bpm) async {
  final gesture = await tester.startGesture(tester.getCenter(_scale));
  final metronome = AudioScope.of(tester.element(find.byType(HomeShell)))
      .metronome;
  final target = metronome.bpm + bpm;
  // The drag begins after a few dp, which count only where nothing else
  // could take the finger.
  await gesture.moveBy(Offset(bpm > 0 ? -7 : 7, 0));
  final left = target - metronome.bpm;
  for (var i = 0; i < left.abs(); i++) {
    await gesture.moveBy(
      Offset(bpm > 0 ? -TempoScale.bpmWidth : TempoScale.bpmWidth, 0),
    );
    await tester.pump(const Duration(milliseconds: 8));
  }
  // A rest before letting go: no speed is left.
  await tester.pump(const Duration(milliseconds: 200));
  await gesture.up();
  await tester.pump();
}

void main() {
  // RF-MET-09: real pointers inside the complete app.
  for (final landscape in [false, true]) {
    testWidgets('dragging left goes faster, right slower ($landscape)', (
      tester,
    ) async {
      final scope = await _open(tester, landscape: landscape);
      expect(scope.metronome.bpm, 80);
      await _slide(tester, 16);
      await tester.pumpAndSettle();
      expect(scope.metronome.bpm, 96);
      await _slide(tester, -20);
      await tester.pumpAndSettle();
      expect(scope.metronome.bpm, 76);
      expect(scope.metronome.isPlaying, isFalse);
      expect(scope.navigation.section, AppSection.metronome);
    });
  }

  testWidgets('a touch without a drag changes nothing', (tester) async {
    final scope = await _open(tester);
    await tester.tapAt(tester.getCenter(_scale) + const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(scope.metronome.bpm, 80);
    expect(scope.metronome.isPlaying, isFalse);
  });

  testWidgets('a throw runs on, slows down and stops on a whole tempo', (
    tester,
  ) async {
    final scope = await _open(tester);
    await tester.fling(_scale, const Offset(-100, 0), 1000);
    await tester.pump();
    final atRelease = scope.metronome.bpm;
    expect(atRelease, greaterThan(85));
    await tester.pumpAndSettle();
    expect(scope.metronome.bpm, greaterThan(atRelease + 20));
    expect(scope.metronome.bpm, lessThan(MetronomeController.maxBpm));
    expect(scope.navigation.section, AppSection.metronome);
  });

  testWidgets('a touch stops a scale that is running', (tester) async {
    final scope = await _open(tester);
    await tester.fling(_scale, const Offset(-100, 0), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(_scale);
    final stopped = scope.metronome.bpm;
    await tester.pumpAndSettle();
    expect(scope.metronome.bpm, closeTo(stopped, 1));
  });

  testWidgets('it stops at both ends and turns back at once', (tester) async {
    final scope = await _open(tester);
    final m = scope.metronome;
    m.setBpm(245);
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(_scale));
    await gesture.moveBy(const Offset(-7, 0));
    for (var i = 0; i < 15; i++) {
      await gesture.moveBy(const Offset(-TempoScale.bpmWidth, 0));
    }
    expect(m.bpm, 250);
    await gesture.moveBy(const Offset(5 * TempoScale.bpmWidth, 0));
    expect(m.bpm, 245);
    await tester.pump(const Duration(milliseconds: 200));
    await gesture.up();
    await tester.pumpAndSettle();
    m.setBpm(35);
    await tester.pumpAndSettle();
    await _slide(tester, -20);
    await tester.pumpAndSettle();
    expect(m.bpm, MetronomeController.minBpm);
    // 7/8 counts eighths, up to 400.
    m.setSignature(TimeSignature.all.firstWhere((s) => s.label == '7/8'));
    m.setBpm(390);
    await tester.pumpAndSettle();
    await _slide(tester, 20);
    await tester.pumpAndSettle();
    expect(m.bpm, 400);
  });

  testWidgets('it goes where −, + and a typed tempo go, and on from there', (
    tester,
  ) async {
    final scope = await _open(tester);
    final m = scope.metronome;
    m.setBpm(120);
    await tester.pump(const Duration(milliseconds: 50));
    // Changed again while the scale is still on its way.
    m.step(3);
    await tester.pumpAndSettle();
    expect(m.bpm, 123);
    await _slide(tester, 5);
    await tester.pumpAndSettle();
    expect(m.bpm, 128);
    // A tempo set during a throw wins over it.
    await tester.fling(_scale, const Offset(-100, 0), 1000);
    await tester.pump(const Duration(milliseconds: 60));
    m.setBpm(60);
    await tester.pumpAndSettle();
    expect(m.bpm, 60);
  });

  testWidgets('while playing the sound follows once the scale rests', (
    tester,
  ) async {
    final scope = await _open(tester);
    final m = scope.metronome;
    await m.start();
    await tester.pump();
    await _slide(tester, 30);
    expect(m.bpm, 110);
    expect(m.isPlaying, isTrue);
    await tester.pump(const Duration(milliseconds: 300));
    expect(m.soundingBpm, 110);
    expect(m.isPlaying, isTrue);
    await m.stop();
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('with animations off it jumps, and still stops on a tempo', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final scope = await _open(tester);
    await _slide(tester, 10);
    expect(scope.metronome.bpm, 90);
    scope.metronome.setBpm(100);
    await tester.pump();
    await _slide(tester, 1);
    expect(scope.metronome.bpm, 101);
  });

  testWidgets('a slider for a screen reader, apart from the button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final scope = await _open(tester);
    final finder = find.bySemanticsLabel('Tempo scale');
    final node = tester.getSemantics(finder);
    expect(node.getSemanticsData().flagsCollection.isSlider, isTrue);
    expect(node.getSemanticsData().value, '80 BPM');
    expect(find.bySemanticsLabel('Start the metronome'), findsOneWidget);
    tester.binding.rootPipelineOwner.visitChildren((owner) {
      owner.semanticsOwner?.performAction(node.id, SemanticsAction.increase);
    });
    await tester.pumpAndSettle();
    // By fives, as a swipe with TalkBack: the exact tempo is typed.
    expect(scope.metronome.bpm, 85);
    expect(scope.metronome.isPlaying, isFalse);
    scope.metronome.setBpm(250);
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(finder)
          .getSemanticsData()
          .hasAction(SemanticsAction.increase),
      isFalse,
    );
    semantics.dispose();
  });

  testWidgets('gesture lock does not lock the scale', (tester) async {
    final scope = await _open(tester, locked: true);
    await _slide(tester, 10);
    await tester.pumpAndSettle();
    expect(scope.metronome.bpm, 90);
    expect(scope.navigation.section, AppSection.metronome);
  });

  for (final size in [
    const Size(320, 568),
    const Size(640, 360),
    const Size(768, 1024),
  ]) {
    testWidgets('small and large layouts with enlarged text: $size', (
      tester,
    ) async {
      final scope = await _open(tester, size: size, scale: 2);
      await tester.ensureVisible(_scale);
      await tester.pumpAndSettle();
      await _slide(tester, 10);
      await tester.pumpAndSettle();
      expect(scope.metronome.bpm, 90);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(_scale).height, greaterThanOrEqualTo(48));
    });
  }

  for (final label in ['1/1', '4/4', '6/8']) {
    testWidgets('the ring of the beats starts and stops in $label', (
      tester,
    ) async {
      final scope = await _open(tester);
      scope.metronome.setSignature(
        TimeSignature.all.firstWhere((s) => s.label == label),
      );
      await tester.pump();
      final rect = tester.getRect(find.byKey(DialLayout.dialKey));
      await tester.tapAt(rect.center + Offset(rect.width * 0.4, 0));
      await tester.pump(const Duration(milliseconds: 100));
      expect(scope.metronome.isPlaying, isTrue);
      await tester.tapAt(rect.center);
      await tester.pump();
      expect(scope.metronome.isPlaying, isFalse);
      expect(scope.metronome.bpm, 80);
    });
  }

  testWidgets('a swipe on the ring changes section, not the tempo', (
    tester,
  ) async {
    final scope = await _open(tester);
    final rect = tester.getRect(find.byKey(DialLayout.dialKey));
    await tester.dragFrom(
      rect.center + Offset(rect.width * 0.4, 0),
      const Offset(-250, 0),
    );
    await tester.pumpAndSettle();
    expect(scope.navigation.section, AppSection.harmony);
    expect(scope.metronome.bpm, 80);
  });
}
