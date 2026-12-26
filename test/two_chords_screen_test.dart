import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/pitch.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/chord_row.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/metronome/time_signature.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'material_ui_finders.dart';

/// A bar clock set by hand, as the metronome would be.
class _Clock extends ChangeNotifier implements BarClock {
  @override
  Duration barLength = const Duration(seconds: 2);

  @override
  double? barPhase;

  @override
  int get soundingBpm => 120;

  @override
  TimeSignature signature = TimeSignature.fourFour;
}

/// A bar clock whose tempo a test can change.
class _TempoClock extends ChangeNotifier implements BarClock {
  @override
  Duration barLength = const Duration(milliseconds: 400);

  @override
  double? barPhase;

  @override
  int soundingBpm = 120;

  @override
  TimeSignature signature = TimeSignature.fourFour;
}

double _hz(int pitchClass) =>
    Note(pitchClass, HarmonyMusic.rootOctave).frequency();

/// | C  A7 | Dm7 G7 | G7 | C |: two bars of two chords, then two of one.
final _giro = Giro(
  const [
    GiroChord(0, 0, ChordQuality.major),
    GiroChord(1, 2, ChordQuality.minor7),
    GiroChord(4, 7, ChordQuality.dominant),
    GiroChord(0, 0, ChordQuality.major),
  ],
  secondHalves: const [
    GiroChord(5, 9, ChordQuality.dominant),
    GiroChord(4, 7, ChordQuality.dominant),
  ],
);

void main() {
  late SilentToneOutput output;
  late _Clock clock;
  late HarmonyController harmony;

  setUp(() {
    output = SilentToneOutput();
    clock = _Clock();
    harmony = HarmonyController(output, clock: clock)
      ..setVoicing(HarmonyVoicing.progression)
      ..debugPlayGiro(_giro);
  });

  // testWidgets for its fake clock: the bar timers run without waiting.
  testWidgets('the held tone changes chord in the middle of a bar of two '
      '(RF-ARM-21)', (tester) async {
    await harmony.tapNote(0); // C
    await tester.pump();
    // Every chord is made ready at the start, the second halves too.
    expect(output.prepared, hasLength(6));
    expect((harmony.step, harmony.half), (0, 0));
    expect(harmony.currentChord?.root, 0);
    expect(output.frequencies.first, closeTo(_hz(0), 1e-9));
    // Halfway through the bar of 2 s: A7.
    await tester.pump(const Duration(seconds: 1));
    expect((harmony.step, harmony.half), (0, 1));
    expect(harmony.currentChord?.root, 9);
    expect(harmony.rootLetter, 5); // A
    expect(output.frequencies.first, closeTo(_hz(9), 1e-9));
    // The next bar: Dm7, then G7.
    await tester.pump(const Duration(seconds: 1));
    expect((harmony.step, harmony.half), (1, 0));
    expect(output.frequencies.first, closeTo(_hz(2), 1e-9));
    await tester.pump(const Duration(seconds: 1));
    expect((harmony.step, harmony.half), (1, 1));
    expect(output.frequencies.first, closeTo(_hz(7), 1e-9));
    // A bar of one chord holds it to its bar line.
    await tester.pump(const Duration(seconds: 1));
    expect((harmony.step, harmony.half), (2, 0));
    await tester.pump(const Duration(seconds: 1));
    expect((harmony.step, harmony.half), (2, 0));
    await tester.pump(const Duration(seconds: 1));
    expect((harmony.step, harmony.half), (3, 0));
    expect(output.frequencies.first, closeTo(_hz(0), 1e-9));
    // And round again, to the first bar's first chord.
    await tester.pump(const Duration(seconds: 2));
    expect((harmony.step, harmony.half), (0, 0));
    await harmony.stop();
  });

  testWidgets('in 3/4 the second chord comes on the third beat', (
    tester,
  ) async {
    clock
      ..signature = TimeSignature.threeFour
      ..barLength = const Duration(milliseconds: 1500);
    await harmony.tapNote(0);
    await tester.pump(const Duration(milliseconds: 900));
    expect(harmony.half, 0, reason: 'still on the second beat');
    await tester.pump(const Duration(milliseconds: 200));
    expect(harmony.half, 1, reason: 'the third beat, at 1 s');
    await harmony.stop();
  });

  testWidgets('on the metronome\'s bar lines, a start late in the first half '
      'changes at its middle', (tester) async {
    clock.barPhase = 0.25; // Half a second into the bar of 2 s.
    await harmony.tapNote(0);
    await tester.pump(const Duration(milliseconds: 400));
    expect(harmony.half, 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(harmony.half, 1, reason: 'the middle of the bar, 0.5 s on');
    expect(harmony.step, 0);
    await harmony.stop();
  });

  testWidgets('a start just before the middle of a bar of two keeps its '
      'chord to the bar line', (tester) async {
    // 0.96 s into the bar of 2 s: the A7 would come 40 ms after the C, too
    // soon to be heard as a chord of its own (the 150 ms rule).
    clock.barPhase = 0.48;
    await harmony.tapNote(0);
    await tester.pump(const Duration(milliseconds: 100));
    expect((harmony.step, harmony.half), (0, 0));
    expect(output.frequencies.first, closeTo(_hz(0), 1e-9));
    await tester.pump(const Duration(milliseconds: 900));
    expect((harmony.step, harmony.half), (0, 0), reason: 'still the C');
    // The bar line, 1.04 s after the touch: Dm7.
    await tester.pump(const Duration(milliseconds: 100));
    expect((harmony.step, harmony.half), (1, 0));
    expect(output.frequencies.first, closeTo(_hz(2), 1e-9));
    await harmony.stop();
  });

  test('on the piano, the half shown is the one the loop is in', () async {
    // Bars of 0.4 s, real time: the piano's chords follow its own clock.
    clock.barLength = const Duration(milliseconds: 400);
    final piano = SilentPianoOutput();
    final harmony = HarmonyController(output, clock: clock, piano: piano)
      ..setVoicing(HarmonyVoicing.progression)
      ..setPitchClass(0)
      ..debugPlayGiro(_giro);
    await harmony.start();
    // The piano plays the second halves.
    expect(piano.secondHalves.nonNulls, hasLength(2));
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect((harmony.step, harmony.half), (0, 0));
    await Future<void>.delayed(const Duration(milliseconds: 220));
    expect((harmony.step, harmony.half), (0, 1));
    expect(harmony.currentChord?.root, 9);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect((harmony.step, harmony.half), (1, 0));
    await harmony.stop();
    harmony.dispose();
  });

  test('a loop carried on from its top, heard late, shows the last bar, '
      'not the second half of the first', () async {
    // A change of tempo carries the loop on (not from the top of the
    // giro); the silent piano starts it at 0, which, 100 ms late, is
    // heard while the last bar still sounds.
    final clock = _TempoClock();
    final piano = SilentPianoOutput();
    final harmony =
        HarmonyController(
            output,
            clock: clock,
            piano: piano,
            outputLatency: () => const Duration(milliseconds: 100),
          )
          ..setVoicing(HarmonyVoicing.progression)
          ..setPitchClass(0)
          ..debugPlayGiro(_giro);
    await harmony.start();
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final plays = piano.plays;
    clock
      ..soundingBpm = 100
      ..barLength = const Duration(milliseconds: 480)
      ..notifyListeners();
    for (var i = 0; i < 20 && piano.plays == plays; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    await Future<void>.delayed(Duration.zero);
    expect(piano.fromTheTop, isFalse);
    // The last bar (C, one chord), not A7 of the first.
    expect((harmony.step, harmony.half), (3, 0));
    await harmony.stop();
    harmony.dispose();
  });

  testWidgets('a bar of two chords is split in the row, only the half heard '
      'lit', (tester) async {
    SharedPreferences.setMockInitialValues({
      'seen_guide': true,
      'seen_swipe_hint': true,
      'section': 'harmony',
    });
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        micInput: FakeMicInput(),
        settings: await AppSettings.load(),
      ),
    );
    await tester.pumpAndSettle();
    final semantics = tester.ensureSemantics();
    final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
    final harmony = scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..debugPlayGiro(_giro);
    await harmony.tapNote(0);
    await tester.pump(const Duration(milliseconds: 100));
    Finder inRow(String text) => find.descendant(
      of: find.byKey(ChordRow.rowKey),
      matching: find.text(text),
    );
    // Two bars a line, so that every chord has the room of a whole cell:
    // both chords of each split bar, each with its numeral.
    expect(ChordRow.barsPerLine(_giro), 2);
    expect(ChordRow.barsPerLine(Progression.blues.giro), 4);
    expect(inRow('C'), findsOneWidget);
    expect(inRow('A7'), findsOneWidget);
    expect(inRow('D−7'), findsOneWidget);
    expect(inRow('G7'), findsOneWidget);
    expect(inRow('VI'), findsOneWidget);
    expect(find.byKey(ChordRow.barKey(2)), findsNothing);
    // The next line, from bar 3: G7 written out after a bar of two, not as
    // a repeat.
    await tester.tap(find.tooltip('Later bars'));
    await tester.pump();
    expect(inRow('3'), findsOneWidget);
    expect(inRow('G7'), findsOneWidget);
    expect(inRow(ChordRow.simile), findsNothing);
    await tester.tap(find.tooltip('Earlier bars'));
    await tester.pump();
    // Both halves in one size.
    double size(String text) =>
        tester.widget<Text>(inRow(text).first).style!.fontSize!;
    expect(size('C'), size('A7'));
    // Said in words: the bar, then its two chords.
    final first = tester.getSemantics(find.byKey(ChordRow.barKey(0)));
    expect(first.label, 'Bar 1 of 4, C major then A7');
    expect(first.flagsCollection.isSelected, Tristate.isTrue);
    // The first half is lit, then the second.
    Color? fill(String text) => tester
        .widget<AnimatedContainer>(
          find
              .ancestor(
                of: inRow(text).first,
                matching: find.byType(AnimatedContainer),
              )
              .first,
        )
        .decoration
        .let((d) => (d as BoxDecoration?)?.color);
    final bronze = fill('C');
    expect(bronze, isNotNull);
    expect(fill('A7'), isNull);
    for (var i = 0; i < 40 && harmony.half == 0; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect((harmony.step, harmony.half), (0, 1));
    expect(fill('A7'), bronze);
    expect(fill('C'), isNull);
    await harmony.stop();
    await tester.pumpAndSettle();
    semantics.dispose();
  });
}

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}
