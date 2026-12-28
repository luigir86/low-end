// The chord menu, while the note alone plays: choosing a chord is one
// change, the chord coming in on the bar line the countdown shows, not the
// note struck again from the top first.
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/loop_transport.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/metronome/time_signature.dart';
import 'package:material_ui/material_ui.dart';

/// A silent piano that writes down each start: a hand-over or not, and
/// from where.
class _Piano extends SilentPianoOutput {
  final starts = <({bool handOver, bool fromTheTop})>[];

  @override
  Future<LoopStart> play({
    required List<PianoChord> chords,
    required PianoStyle style,
    required int bpm,
    required TimeSignature signature,
    required double a4,
    required double volume,
    int phase = 0,
    List<PianoChord?> secondHalves = const [],
    bool fromTheTop = false,
    bool onTheBeat = false,
    bool patient = false,
    bool handOver = false,
    int Function(int bars)? landsOn,
  }) {
    starts.add((handOver: handOver, fromTheTop: fromTheTop));
    return super.play(
      chords: chords,
      style: style,
      bpm: bpm,
      signature: signature,
      a4: a4,
      volume: volume,
      phase: phase,
      secondHalves: secondHalves,
      fromTheTop: fromTheTop,
      onTheBeat: onTheBeat,
      patient: patient,
      handOver: handOver,
      landsOn: landsOn,
    );
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('from the note alone, a chord from the menu comes in once, '
      'handed over on the bar line', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final piano = _Piano();
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        micInput: FakeMicInput(),
        pianoOutput: piano,
        settings: AppSettings()..rememberSection(AppSection.harmony),
      ),
    );
    await _settle(tester);
    final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
    final harmony = scope.harmony
      ..setVoicing(HarmonyVoicing.root)
      ..setStyle(HarmonyStyle.beat);
    await _settle(tester);
    await harmony.start();
    await _settle(tester);
    expect(harmony.isPlaying, isTrue);
    piano.starts.clear();

    await tester.tap(find.byKey(const Key('chordMenu')));
    await _settle(tester);
    await tester.tap(find.text('Minor (−)').last);
    await _settle(tester);

    expect(harmony.music.voicing, HarmonyVoicing.chord);
    expect(harmony.music.chord, ChordQuality.minor);
    // One start only, the hand-over: before the fix the note was first
    // struck again from the top (setChord alone), then the hand-over began
    // while that start was under way and was lost.
    expect(piano.starts, hasLength(1));
    expect(piano.starts.single.handOver, isTrue);
    expect(harmony.waitLeft, isNotNull);
    expect(tester.takeException(), isNull);
    await harmony.stop();
    await _settle(tester);
  });
}
