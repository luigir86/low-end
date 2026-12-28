import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/chord_row.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/harmony/harmony_key_sheets.dart';
import 'package:low_end/features/harmony/harmony_names.dart'
    show progressionSong;
import 'package:low_end/widgets/dial.dart';
import 'package:low_end/widgets/style_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'material_ui_finders.dart';

Future<AudioScope> _launch(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  bool portrait = false,
  PianoOutput? piano,
}) async {
  SharedPreferences.setMockInitialValues({
    'seen_guide': true,
    'seen_swipe_hint': true,
    'section': 'metronome',
    ...prefs,
  });
  if (portrait) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
  }
  await tester.pumpWidget(
    LowEndApp(
      toneOutput: SilentToneOutput(),
      pianoOutput: piano,
      micInput: FakeMicInput(),
      settings: await AppSettings.load(),
    ),
  );
  await tester.pumpAndSettle();
  return AudioScope.of(tester.element(find.byType(HomeShell)));
}

void main() {
  testWidgets('the tempo keeps its name when stopped', (tester) async {
    await _launch(tester, portrait: true);
    expect(find.text('♩ Andante'), findsOneWidget);
    expect(find.text('Tap to start'), findsOneWidget);
  });

  testWidgets(
    'tapping the current tab changes nothing: a tab only goes to its section',
    (tester) async {
      final scope = await _launch(tester, portrait: true);
      scope.metronome.start();
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.tooltip('Metronome'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(scope.metronome.isPlaying, isTrue);
      scope.metronome.stop();
    },
  );

  testWidgets('the dial writes a chord once, as on a lead sheet, and says '
      'it in words', (tester) async {
    final scope = await _launch(tester, portrait: true);
    final semantics = tester.ensureSemantics();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    scope.harmony
      ..setVoicing(HarmonyVoicing.chord)
      ..setChord(ChordQuality.minor);
    await scope.harmony.tapNote(9);
    await tester.pump(const Duration(milliseconds: 500));
    // "A−": the root once, the minus raised beside it; no "A minor" under
    // a big "A" any more.
    expect(find.text('−'), findsOneWidget);
    expect(find.text('A minor'), findsNothing);
    // The hub is part of the stop button, which says it in words.
    final minor = tester.getSemantics(find.text('−')).label;
    expect(minor, contains('A minor'));
    expect(minor, isNot(contains('−')));
    scope.harmony.setChord(ChordQuality.dominant);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('7'), findsOneWidget);
    expect(tester.getSemantics(find.text('7')).label, contains('A 7th'));
    await scope.harmony.stop();
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('the chords of a progression are under the circle, four bars '
      'at a time, the bar playing in bronze', (tester) async {
    final scope = await _launch(tester, portrait: true);
    final semantics = tester.ensureSemantics();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    final harmony = scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setProgression(Progression.blues);
    Finder inRow(String text) => find.descendant(
      of: find.byKey(ChordRow.rowKey),
      matching: find.text(text),
    );
    await harmony.tapNote(5);
    await tester.pump(const Duration(milliseconds: 500));
    // Which progression, in the hub; the numerals are no longer there.
    expect(find.text('Blues in F'), findsOneWidget);
    expect(find.text('I–I–I–I', findRichText: true), findsNothing);
    // The first line: no bar number (it plainly starts at 1), F7 once and
    // then the repeat sign, a numeral under each bar.
    expect(inRow('1'), findsNothing);
    expect(inRow('F7'), findsOneWidget);
    expect(inRow(ChordRow.simile), findsNWidgets(3));
    expect(inRow('I'), findsNWidgets(4));
    // The bar playing is said in words, with its chord, and is selected.
    final first = tester.getSemantics(find.byKey(ChordRow.barKey(0)));
    expect(first.label, 'Bar 1 of 12, F 7th');
    expect(first.flagsCollection.isSelected, Tristate.isTrue);
    // The arrows show the next line, and the one before; on the first line
    // there is none before, and its arrow is hidden.
    expect(find.tooltip('Earlier bars'), findsNothing);
    await tester.tap(find.tooltip('Later bars'));
    await tester.pump();
    expect(inRow('5'), findsOneWidget);
    expect(inRow('B♭7'), findsOneWidget);
    await tester.tap(find.tooltip('Earlier bars'));
    await tester.pump();
    expect(inRow('5'), findsNothing);
    expect(inRow('1'), findsNothing);

    // A progression of four bars: no arrows, and no next chord, as all of
    // it is in sight.
    harmony.setProgression(Progression.twoFiveOne);
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.descendant(
        of: find.byKey(ChordRow.rowKey),
        matching: find.byType(IconButton),
      ),
      findsNothing,
    );
    expect(find.byKey(ChordRow.nextKey), findsNothing);
    for (final numeral in ['ii', 'V', 'I', 'VI']) {
      expect(inRow(numeral), findsOneWidget, reason: numeral);
    }
    // A progression named by its numerals says only its key in the hub.
    expect(find.textContaining('ii–V–I in'), findsNothing);
    expect(find.text('F\u00A0major'), findsOneWidget);
    await harmony.stop();
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('in the last bar of a line the chord the next line starts '
      'with takes the place of the right arrow (RF-ARM-20)', (tester) async {
    final scope = await _launch(tester, portrait: true);
    final semantics = tester.ensureSemantics();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    final harmony = scope.harmony
      ..setPitchClass(5)
      ..setVoicing(HarmonyVoicing.progression)
      ..setProgression(Progression.blues);
    await tester.pumpAndSettle();
    Finder inRow(String text) => find.descendant(
      of: find.byKey(ChordRow.rowKey),
      matching: find.text(text),
    );
    Future<void> reach(int bar) async {
      for (var i = 0; harmony.step != bar; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(i, lessThan(3000), reason: 'bar ${bar + 1} never came');
      }
      await tester.pump(const Duration(milliseconds: 300));
    }

    await harmony.tapNote(5);
    await reach(2);
    expect(find.byKey(ChordRow.nextKey), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    // Bar 4, the last of the first line: "then B♭7" instead of the arrow.
    await reach(3);
    expect(find.byKey(ChordRow.nextKey), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
    expect(inRow('then'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(ChordRow.nextKey)).label,
      contains('then B♭ 7th'),
    );
    // Touching it shows the next line, as the arrow; the music stays.
    await tester.tap(find.byKey(ChordRow.nextKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(harmony.step, 3);
    expect(inRow('5'), findsOneWidget);
    expect(find.byKey(ChordRow.nextKey), findsNothing);
    // The last line: no line after it, so no right arrow ...
    await reach(8);
    expect(inRow('9'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
    expect(find.tooltip('Earlier bars'), findsOneWidget);
    // ... until its last bar, which says where the blues goes back to.
    await reach(11);
    expect(
      tester.getSemantics(find.byKey(ChordRow.nextKey)).label,
      contains('then F 7th'),
    );
    await harmony.stop();
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('touching a bar only chooses where the progression starts, the '
      'bronze edge stays on it, and no touch starts or stops the music '
      '(RF-ARM-20)', (tester) async {
    final scope = await _launch(tester, portrait: true);
    final semantics = tester.ensureSemantics();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    final harmony = scope.harmony
      ..setPitchClass(5)
      ..setVoicing(HarmonyVoicing.progression)
      ..setProgression(Progression.blues);
    await tester.pumpAndSettle();
    // Stopped: the first bar is where it starts.
    expect(
      tester.getSemantics(find.byKey(ChordRow.barKey(0))).value,
      'Starts here',
    );
    Tristate lit(int bar) => tester
        .getSemantics(find.byKey(ChordRow.barKey(bar)))
        .flagsCollection
        .isSelected;
    await tester.tap(find.tooltip('Later bars'));
    await tester.pump();
    String? edge(int bar) =>
        tester.getSemantics(find.byKey(ChordRow.barKey(bar))).value;
    // Stopped, a touch on bar 5 only chooses it: nothing sounds, the edge
    // moves there, and its line stays on screen.
    await tester.tap(find.byKey(ChordRow.barKey(4)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(harmony.isPlaying, isFalse);
    expect(harmony.music.startBar, 4);
    expect(edge(4), 'Starts here');
    expect(edge(5), isNot('Starts here'));
    // The centre starts the blues there: B♭7 sounds.
    harmony.start();
    await tester.pump(const Duration(milliseconds: 500));
    expect(harmony.isPlaying, isTrue);
    expect(harmony.step, 4);
    expect(harmony.currentChord?.root, 10);
    expect(lit(4), Tristate.isTrue);
    // Playing on, the bar it started from keeps its bronze edge.
    while (harmony.step != 5) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(lit(5), Tristate.isTrue);
    expect(edge(4), 'Starts here');
    expect(edge(5), isNot('Starts here'));
    // Playing, a touch on another bar moves the music there, and the edge
    // with it.
    await tester.tap(find.byKey(ChordRow.barKey(6)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(harmony.isPlaying, isTrue);
    expect(harmony.music.startBar, 6);
    expect(edge(6), 'Starts here');
    expect(edge(4), isNot('Starts here'));
    // A touch on the bar playing does not stop it: it goes back to its top
    // on the bar line, and becomes the bar it starts from.
    final playing = harmony.step;
    expect(playing, inInclusiveRange(4, 7));
    await tester.tap(find.byKey(ChordRow.barKey(playing)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(harmony.isPlaying, isTrue);
    expect(harmony.music.startBar, playing);
    // Stopped from the centre, the edge is where it was.
    await harmony.stop();
    await tester.pumpAndSettle();
    expect(harmony.isPlaying, isFalse);
    expect(edge(playing), 'Starts here');
    harmony.start();
    await tester.pump(const Duration(milliseconds: 500));
    expect(harmony.isPlaying, isTrue);
    expect(harmony.step, playing);
    await harmony.stop();
    await tester.pumpAndSettle();
    // Another progression starts from its first bar again.
    harmony.setProgression(Progression.minorBlues);
    expect(harmony.music.startBar, 0);
    semantics.dispose();
  });

  testWidgets('a touch across a bar line never stops the progression '
      '(RF-ARM-20)', (tester) async {
    final scope = await _launch(tester, portrait: true);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    final harmony = scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setProgression(Progression.blues);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ChordRow.barKey(0)));
    harmony.start();
    await tester.pump(const Duration(milliseconds: 500));
    expect(harmony.step, 0);
    // The finger comes down on bar 2 while bar 1 plays, and lifts once bar
    // 2 has come round.
    final finger = await tester.startGesture(
      tester.getCenter(find.byKey(ChordRow.barKey(1))),
    );
    while (harmony.step != 1) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await finger.up();
    await tester.pump();
    expect(harmony.isPlaying, isTrue);
    await harmony.stop();
    await tester.pumpAndSettle();
  });

  testWidgets('going to another bar, the bar heard stays bronze and the one '
      'coming has the bronze outline until the bar line (RF-ARM-20)', (
    tester,
  ) async {
    final scope = await _launch(
      tester,
      portrait: true,
      piano: SilentPianoOutput(),
    );
    final semantics = tester.ensureSemantics();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    final harmony = scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setProgression(Progression.oneSixFourFive);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ChordRow.barKey(2)));
    harmony.start();
    await tester.pump(const Duration(milliseconds: 500));
    expect(harmony.step, 2);
    await tester.tap(find.byKey(ChordRow.barKey(0)));
    await tester.pump();
    SemanticsNode bar(int b) =>
        tester.getSemantics(find.byKey(ChordRow.barKey(b)));
    expect(harmony.leavingBar, 2);
    expect(bar(2).flagsCollection.isSelected, Tristate.isTrue);
    expect(bar(0).flagsCollection.isSelected, isNot(Tristate.isTrue));
    expect(bar(0).value, 'Starts here');
    while (harmony.leavingBar != null) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump();
    expect(bar(0).flagsCollection.isSelected, Tristate.isTrue);
    await harmony.stop();
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('the key is written out and a numeral says its degree', (
    tester,
  ) async {
    final scope = await _launch(tester, portrait: true);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    scope.harmony
      ..setPitchClass(9)
      ..setProgression(Progression.twoFiveOne)
      ..setVoicing(HarmonyVoicing.progression);
    await tester.pumpAndSettle();
    // The key's words held together: a wrapped line keeps "A major" whole.
    // On two lines, each whole; read aloud as one.
    expect(find.text('ii–V–I'), findsAtLeast(1));
    expect(find.text('A\u00A0major'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('ii–V–I in A\u00A0major')),
      findsAtLeast(1),
    );

    // No numerals on the circle: they are under it and in the sheet.
    expect(
      find.descendant(
        of: find.byKey(DialLayout.dialKey),
        matching: find.text('ii'),
      ),
      findsNothing,
    );
    unawaited(showKeySheet(tester.element(find.byType(HomeShell))));
    await tester.pumpAndSettle();
    expect(find.text('Key: A\u00A0major'), findsOneWidget);
    expect(find.text('Supertonic'), findsOneWidget);
    // In the sheet, and in the row under the circle.
    expect(find.text('B−7'), findsNWidgets(2));
    expect(find.text('Legend'), findsOneWidget);
  });

  testWidgets('the key sheet has vi for Am7 and VI for A7, on the same note', (
    tester,
  ) async {
    final scope = await _launch(tester, portrait: true);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    scope.harmony
      ..setPitchClass(0)
      ..setProgression(Progression.circleOfFifths)
      ..setVoicing(HarmonyVoicing.progression);
    await tester.pumpAndSettle();
    unawaited(showKeySheet(tester.element(find.byType(HomeShell))));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('degree-vi-minor7')), findsOneWidget);
    expect(find.byKey(const ValueKey('degree-VI-dominant')), findsOneWidget);
    expect(find.text('A−7'), findsOneWidget);
    expect(find.text('A7'), findsOneWidget);
  });

  testWidgets('the key sheet of Rhythm changes has I for Cmaj7 and for C7 '
      '(RF-ARM-21)', (tester) async {
    final scope = await _launch(tester, portrait: true);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    scope.harmony
      ..setPitchClass(0)
      ..setProgression(Progression.rhythmChanges)
      ..setVoicing(HarmonyVoicing.progression);
    await tester.pumpAndSettle();
    unawaited(showKeySheet(tester.element(find.byType(HomeShell))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Two rows on I, one per chord, each with a key of its own.
    expect(find.byKey(const ValueKey('degree-I-major7')), findsOneWidget);
    expect(find.byKey(const ValueKey('degree-I-dominant')), findsOneWidget);
  });

  testWidgets(
    'the card under C♯ peeks out of the circle and writes it D♭, silently',
    (tester) async {
      final scope = await _launch(tester, portrait: true);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.tooltip('Harmony'),
        ),
      );
      await tester.pumpAndSettle();
      final harmony = scope.harmony
        ..setChord(ChordQuality.major)
        ..setVoicing(HarmonyVoicing.chord);
      await tester.pumpAndSettle();
      final tab = find.byKey(const ValueKey('respell-1'));
      expect(tab, findsOneWidget);
      // F♯ sits at six o'clock on the circle of fifths: the middle of its
      // tab is below the dial's square, and is still touched there.
      final fSharp = find.byKey(const ValueKey('respell-6'));
      final dial = tester.getRect(find.byKey(DialLayout.dialKey));
      expect(tester.getCenter(fSharp).dy, greaterThan(dial.bottom));
      await tester.tap(fSharp);
      // The cards trade places: meanwhile the painter writes both names,
      // the key's own name is hidden.
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester
            .widget<Opacity>(
              find
                  .ancestor(of: find.text('G♭'), matching: find.byType(Opacity))
                  .first,
            )
            .opacity,
        0,
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Opacity>(
              find
                  .ancestor(of: find.text('G♭'), matching: find.byType(Opacity))
                  .first,
            )
            .opacity,
        1,
      );
      expect(harmony.music.spelledFlat(6), isTrue);
      expect(find.text('G♭'), findsOneWidget);
      expect(find.text('D♭'), findsNothing);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(harmony.music.spelledFlat(1), isTrue);
      expect(harmony.isPlaying, isFalse);
      expect(find.text('D♭'), findsOneWidget);
      expect(find.text('C♯'), findsNothing);
      // The screen reader hears what it does: write it C♯ again.
      expect(find.bySemanticsLabel(RegExp('C♯')), findsWidgets);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      expect(harmony.music.spelledFlat(1), isFalse);
    },
  );

  testWidgets('with a progression the tonic is said to be the tonic, and '
      'follows the key', (tester) async {
    final handle = tester.ensureSemantics();
    final scope = await _launch(tester, portrait: true);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    scope.harmony
      ..setVoicing(HarmonyVoicing.progression)
      ..setProgression(Progression.oneSixFourFive)
      ..setPitchClass(0);
    await tester.pumpAndSettle();
    String? valueOf(String note) =>
        tester.getSemantics(find.bySemanticsLabel('Play $note')).value;
    expect(valueOf('C'), 'Tonic');
    expect(valueOf('G'), isEmpty);
    scope.harmony.setPitchClass(7);
    await tester.pumpAndSettle();
    expect(valueOf('G'), 'Tonic');
    expect(valueOf('C'), isEmpty);
    // In Chord mode there is no key, so no tonic.
    scope.harmony.setVoicing(HarmonyVoicing.chord);
    await tester.pumpAndSettle();
    expect(valueOf('G'), isEmpty);
    handle.dispose();
  });

  test('chord qualities name their notes as intervals', () {
    expect(ChordQuality.major.intervals, ['3', '5']);
    expect(ChordQuality.minor.intervals, ['♭3', '5']);
    expect(ChordQuality.dominant.intervals, ['3', '5', '♭7']);
    expect(ChordQuality.dominantFlat9.intervals, ['3', '5', '♭7', '♭9']);
    expect(ChordQuality.major7.intervals, ['3', '5', '7']);
    expect(ChordQuality.minor7.intervals, ['♭3', '5', '♭7']);
    expect(ChordQuality.halfDiminished.intervals, ['♭3', '♭5', '♭7']);
    expect(ChordQuality.diminished.intervals, ['♭3', '♭5']);
    expect(ChordQuality.sus4.intervals, ['4', '5']);
  });

  testWidgets('in Chord mode the hub writes each note with its role under it; '
      'the circle has names only, in Chord mode and in a progression', (
    tester,
  ) async {
    final scope = await _launch(tester, portrait: true);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    final harmony = scope.harmony
      ..setPitchClass(0)
      ..setChord(ChordQuality.dominant)
      ..setVoicing(HarmonyVoicing.chord);
    await tester.pumpAndSettle();
    // Stopped: no intervals.
    expect(find.text('♭7'), findsNothing);
    await harmony.tapNote(0);
    await tester.pump(const Duration(milliseconds: 500));
    // In the hub, under C E G B♭: 1 3 5 ♭7, once each.
    for (final i in ['1', '3', '5', '♭7']) {
      expect(
        find.descendant(
          of: find.byKey(DialLayout.dialKey),
          matching: find.text(i),
        ),
        findsOneWidget,
        reason: i,
      );
    }
    await harmony.stop();
    await tester.pumpAndSettle();
    harmony
      ..setProgression(Progression.oneSixFourFive)
      ..setVoicing(HarmonyVoicing.progression);
    await tester.pumpAndSettle();
    await harmony.tapNote(0);
    await tester.pump(const Duration(milliseconds: 500));
    // No numeral on the circle: the progression is read under it.
    Finder onDial(String text) => find.descendant(
      of: find.byKey(DialLayout.dialKey),
      matching: find.text(text),
    );
    for (final n in ['I', 'ii', 'IV', 'V', 'vi', 'viiø']) {
      expect(onDial(n), findsNothing, reason: n);
    }
    expect(onDial('5'), findsNothing);
    await harmony.stop();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'a note out of the key is written on the circle as the chord sounding writes it',
    (tester) async {
      final scope = await _launch(tester, portrait: true);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.tooltip('Harmony'),
        ),
      );
      await tester.pumpAndSettle();
      scope.harmony
        ..setVoicing(HarmonyVoicing.chord)
        ..setChord(ChordQuality.dominant);
      await scope.harmony.tapNote(11); // B7: B D♯ F♯ A
      await tester.pump();
      // On the circle and in the hub, the same way.
      expect(find.text('D♯'), findsNWidgets(2));
      expect(find.text('E♭'), findsNothing);
      await scope.harmony.stop();
      await tester.pump();
      // Stopped, it is written as before.
      expect(find.text('E♭'), findsOneWidget);
    },
  );

  testWidgets('an example song sets key, progression and tempo', (
    tester,
  ) async {
    final scope = await _launch(tester, portrait: true);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.tooltip('Harmony'),
      ),
    );
    await tester.pumpAndSettle();
    // The songs have their own button, before the progression menu.
    expect(find.tooltip('Songs'), findsNothing, reason: 'chord');
    await tester.tap(find.byKey(const Key('voicingMenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Progression').last);
    await tester.pumpAndSettle();
    await tester.tap(find.tooltip('Songs'));
    await tester.pumpAndSettle();
    // In the sections of the progression menu.
    for (final heading in ['Pop and rock', 'Blues', 'Jazz']) {
      expect(find.text(heading), findsOneWidget);
    }
    expect(
      tester.getTopLeft(find.text('Stand by Me')).dy,
      lessThan(tester.getTopLeft(find.text('Blues')).dy),
    );
    // Each song shows the style it sets with the style menu's picture: the
    // footprints for the five jazz standards, walked.
    expect(
      find.byWidgetPredicate(
        (w) => w is StyleIcon && w.glyph == StyleGlyph.footprints,
      ),
      findsNWidgets(5),
    );
    expect(
      find.textContaining('Walking bass', findRichText: true),
      findsNWidgets(5),
    );
    // The Canon and the bossa.
    expect(
      find.textContaining('Arpeggio', findRichText: true),
      findsNWidgets(2),
    );
    expect(find.byIcon(Icons.directions_walk), findsNothing);
    // Lower down the sheet: scrolled to first.
    await tester.ensureVisible(find.text('Blue Bossa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blue Bossa'));
    await tester.pumpAndSettle();
    expect(scope.harmony.music.voicing, HarmonyVoicing.progression);
    expect(scope.harmony.music.progression, Progression.minorTwoFiveOne);
    expect(scope.harmony.music.note.pitchClass, 0);
    expect(scope.metronome.bpm, 126);
  });

  test('the example songs follow the order of the progression menu', () {
    final order = [for (final s in exampleSongs) s.progression.index];
    expect(order, [...order]..sort());
    // And the menu names the same song as the list.
    for (final s in exampleSongs) {
      expect(progressionSong(s.progression), s.title);
    }
  });

  test('every example song has a name, a key and a sensible tempo', () {
    expect(exampleSongs, isNotEmpty);
    for (final s in exampleSongs) {
      expect(s.title, isNotEmpty);
      expect(s.artist, isNotEmpty);
      expect(s.pitchClass, inInclusiveRange(0, 11));
      expect(s.bpm, inInclusiveRange(60, 200));
    }
    // Never in D♭ or G♭: no spelling to choose.
    expect(
      exampleSongs
          .map((s) => s.pitchClass)
          .toSet()
          .intersection(HarmonyController.respellable),
      isEmpty,
    );
  });
}
