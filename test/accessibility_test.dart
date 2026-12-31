import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/install_app.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/track_files.dart';
import 'package:low_end/audio/track_output.dart';
import 'package:low_end/features/harmony/chord_row.dart';
import 'package:low_end/features/harmony/giro_text.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/harmony/harmony_panel.dart';
import 'package:low_end/features/songs/song.dart';
import 'package:low_end/features/songs/song_bars.dart';
import 'package:low_end/features/songs/song_share_page.dart';
import 'package:low_end/widgets/dial.dart';
import 'package:low_end/widgets/twelve_keys.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'material_ui_finders.dart';

/// Checks the main screens against Flutter's accessibility guidelines: touch
/// targets of at least 48 dp, a label on every tappable element, and text
/// contrast of at least 4.5:1 (3:1 for large text), as WCAG 2.1 AA asks.
Future<void> expectAccessible(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

Future<void> pumpApp(
  WidgetTester tester, {
  MicInput? mic,
  ThemeMode? themeMode,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  if (themeMode == ThemeMode.dark) {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
  }
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    LowEndApp(
      toneOutput: SilentToneOutput(),
      micInput: mic ?? FakeMicInput(),
      trackOutput: SilentTrackOutput(),
      trackFiles: FakeTrackFiles(
        next: const TrackRef(uri: 'content://song', name: 'Blue Bossa.mp3'),
      ),
    ),
  );
  await tester.pumpAndSettle();
  // The app opens on the metronome; these checks start from the tuner.
  await tester.tap(find.tooltip('Tuner'));
  await tester.pumpAndSettle();
}

class _SafariTab implements InstallPlatform {
  @override
  InstallWay get way => InstallWay.homeScreen;

  @override
  bool get onPhone => true;

  @override
  Future<bool> openBrowserWindow() async => false;

  @override
  void listen(VoidCallback changed) {}
}

/// The Harmony and Metronome tabs: their names are not written anywhere
/// else on the screen.
final _harmonyTab = find.descendant(
  of: find.byType(NavigationBar),
  matching: find.tooltip('Harmony'),
);
final _playerTab = find.descendant(
  of: find.byType(NavigationBar),
  matching: find.tooltip('Player'),
);
final _metronomeTab = find.descendant(
  of: find.byType(NavigationBar),
  matching: find.tooltip('Metronome'),
);

/// Does the ring's custom action called [label], as a screen reader would.
void _customAction(WidgetTester tester, String label) {
  final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
  SemanticsNode? found;
  int? id;
  void visit(SemanticsNode node) {
    for (final action
        in node.getSemanticsData().customSemanticsActionIds ?? const <int>[]) {
      if (CustomSemanticsAction.getAction(action)?.label == label) {
        found = node;
        id = action;
      }
    }
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(owner.rootSemanticsNode!);
  expect(found, isNotNull, reason: 'no action "$label"');
  owner.performAction(found!.id, SemanticsAction.customAction, id);
}

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    // The app is always dark; the phone's own setting must change nothing.
    testWidgets(
      'every screen meets the guidelines (phone set to ${mode.name})',
      (tester) async {
        final handle = tester.ensureSemantics();
        final mic = FakeMicInput();
        await pumpApp(tester, mic: mic, themeMode: mode);
        await expectAccessible(tester);

        // A note slightly flat, then in tune: both colours must stay readable.
        for (final hz in [97.0, 98.0]) {
          for (var i = 0; i < 5; i++) {
            mic.add(_sine(hz, 1600, chunk: i));
            await tester.pump();
          }
          await tester.pump(const Duration(milliseconds: 200));
          await expectAccessible(tester);
        }

        await tester.tap(_harmonyTab.first);
        await tester.pumpAndSettle();
        await expectAccessible(tester);
        // A progression adds the button of the example songs to the row.
        await tester.tap(find.byKey(const Key('voicingMenu')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Progression').last);
        await tester.pumpAndSettle();
        expect(find.tooltip('Songs'), findsOneWidget);
        await expectAccessible(tester);

        await tester.tap(_metronomeTab);
        await tester.pumpAndSettle();
        await expectAccessible(tester);

        // The Player, empty and then with a track, playing and not.
        await tester.tap(_playerTab);
        await tester.pumpAndSettle();
        await expectAccessible(tester);
        await tester.tap(find.byKey(const Key('playerHub')));
        await tester.pumpAndSettle();
        await expectAccessible(tester);
        await tester.tap(find.byKey(const Key('playerHub')));
        await tester.pump(const Duration(milliseconds: 300));
        await expectAccessible(tester);
        expect(find.tooltip('Mark start'), findsOneWidget);
        _customAction(tester, 'Mark the start here');
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.tooltip('Mark end'), findsOneWidget);
        final dial = tester.getRect(find.byKey(DialLayout.dialKey));
        final geometry = DialGeometry(dial.size);
        await tester.tapAt(
          dial.topLeft +
              geometry.center +
              Offset(geometry.ringInner + geometry.ringWidth / 2, 0),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.tooltip('Mark end'));
        await tester.pump(const Duration(milliseconds: 600));
        // The button turns on, its text fading to the new colour (0.2 s).
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.bySemanticsLabel(RegExp(r'^Start ')), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp(r'^End \d')), findsOneWidget);
        await expectAccessible(tester);
        handle.dispose();
      },
    );
  }

  testWidgets('"Install the app" and its guide meet the guidelines', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        micInput: FakeMicInput(),
        install: AppInstall(platform: _IPhoneTab()),
      ),
    );
    await tester.pumpAndSettle();
    await expectAccessible(tester);
    await tester.tap(find.byKey(const Key('installApp')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('installGuide')), findsOneWidget);
    await expectAccessible(tester);
    handle.dispose();
  });

  testWidgets('the first-launch question meets the guidelines', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final handle = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        micInput: FakeMicInput(),
        settings: await AppSettings.load(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('welcome_tuner')), findsOneWidget);
    await expectAccessible(tester);
    handle.dispose();
  });

  testWidgets('screen readers hear the note and whether it is in tune', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final mic = FakeMicInput();
    await pumpApp(tester, mic: mic);
    for (var i = 0; i < 5; i++) {
      mic.add(_sine(98, 1600, chunk: i));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.getSemantics(find.bySemanticsLabel('G2, In tune')),
      matchesSemantics(label: 'G2, In tune', isLiveRegion: true),
    );
    handle.dispose();
  });

  testWidgets('the songs and the page where one is written meet the '
      'guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'seen_guide': true,
      'seen_swipe_hint': true,
      'section': 'harmony',
      'note_names': 'letters',
    });
    final settings = await AppSettings.load();
    settings.songs.save(
      Song(
        title: 'Ballad',
        pitchClass: 7,
        giro: giroFromText('I | vi | IV V | I'),
        bpm: 72,
        style: HarmonyStyle.arpeggio,
      ),
    );
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        pianoOutput: SilentPianoOutput(),
        micInput: FakeMicInput(),
        settings: settings,
        // A tab of Safari: the list warns, and the guide carries the songs.
        install: AppInstall(platform: _SafariTab()),
      ),
    );
    await tester.pumpAndSettle();
    final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
    await scope.actions.call('harmony_set', {
      'voicing': 'progression',
      'song': 'Ballad',
    });
    await tester.pumpAndSettle();
    await expectAccessible(tester);

    // The two pages of the list.
    await tester.tap(find.tooltip('Songs'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('newSong')), findsOneWidget);
    expect(find.byKey(const Key('songsSafariNote')), findsOneWidget);
    await expectAccessible(tester);
    await tester.tap(find.byKey(const Key('songsInstall')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('installCopySongs')), findsOneWidget);
    await expectAccessible(tester);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Examples'));
    await tester.pumpAndSettle();
    await expectAccessible(tester);
    Navigator.of(tester.element(find.text('Examples'))).pop();
    await tester.pumpAndSettle();

    // The page, its chords, the key, and the bar that plays.
    await tester.tap(find.byKey(const Key('editSongButton')));
    await tester.pumpAndSettle();
    await expectAccessible(tester);
    await tester.tap(find.byKey(SongBars.chordKey(2, 1)));
    await tester.pumpAndSettle();
    expect(find.byType(SongChordPanel), findsOneWidget);
    await expectAccessible(tester);
    await tester.tap(find.byKey(const Key('songListen')));
    await tester.pump(const Duration(seconds: 1));
    await expectAccessible(tester);
    await tester.tap(find.byKey(const Key('songListen')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songBarDone')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songKey')));
    await tester.pumpAndSettle();
    await expectAccessible(tester);
    Navigator.of(tester.element(find.byType(TwelveKeys))).pop();
    await tester.pumpAndSettle();
    // Chords changed, there is a button to go back; then the page that shares.
    await tester.ensureVisible(find.byKey(const Key('songLength')));
    await tester.tap(find.byKey(const Key('songLength')));
    await tester.pumpAndSettle();
    await expectAccessible(tester);
    await tester.tap(find.text('8').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('songRestore')));
    await tester.pumpAndSettle();
    await expectAccessible(tester);
    await tester.tap(find.byKey(const Key('shareSong')));
    await tester.pumpAndSettle();
    expect(find.byType(SongSharePage), findsOneWidget);
    await expectAccessible(tester);
    handle.dispose();
  });

  testWidgets('every bar opened over the circle meets the guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'seen_guide': true,
      'seen_swipe_hint': true,
      'section': 'harmony',
    });
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        pianoOutput: SilentPianoOutput(),
        micInput: FakeMicInput(),
        settings: await AppSettings.load(),
      ),
    );
    await tester.pumpAndSettle();
    final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
    await scope.actions.call('harmony_set', {
      'voicing': 'progression',
      'progression': 'blues',
    });
    await tester.pumpAndSettle();
    // Closed: the arrow over the row.
    expect(find.byKey(ChordSheet.arrowKey), findsOneWidget);
    await expectAccessible(tester);
    await tester.tap(find.byKey(ChordSheet.arrowKey));
    await tester.pumpAndSettle();
    expect(find.byKey(ChordSheet.sheetKey), findsOneWidget);
    await expectAccessible(tester);
    handle.dispose();
  });

  testWidgets('harmony keys and the reference pitch are labelled', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);
    await tester.tap(_harmonyTab.first);
    await tester.pumpAndSettle();
    // Each key says what a touch does.
    expect(find.bySemanticsLabel('Play A'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Play A'));
    await tester.pump();
    expect(find.bySemanticsLabel('Stop A'), findsOneWidget);

    await tester.tap(find.tooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Reference A')), findsWidgets);
    await expectAccessible(tester);

    // The page of the version and licences, opened from the settings.
    await tester.scrollUntilVisible(find.text('Version and licenses'), 100);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Version and licenses'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Source code'), 100);
    await tester.pumpAndSettle();
    expect(find.text('Source code'), findsOneWidget);
    await expectAccessible(tester);
    handle.dispose();
  });

  testWidgets('screens fit with the largest text size', (tester) async {
    await pumpApp(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    await tester.tap(_harmonyTab.first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(
      find.descendant(
        of: find.byKey(DialLayout.dialKey),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Text && w.data == 'A' && w.key != HarmonyPanel.restSignKey,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await tester.tap(_metronomeTab);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await tester.tap(_playerTab);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });
}

Float64List _sine(double hz, int length, {int chunk = 0, int rate = 16000}) =>
    Float64List.fromList([
      for (var i = chunk * length; i < (chunk + 1) * length; i++)
        0.3 * math.sin(2 * math.pi * hz * i / rate),
    ]);

/// Safari on an iPhone, in a tab: the guide to the Home Screen.
class _IPhoneTab implements InstallPlatform {
  @override
  InstallWay get way => InstallWay.homeScreen;

  @override
  bool get onPhone => true;

  @override
  Future<bool> openBrowserWindow() async => false;

  @override
  void listen(VoidCallback changed) {}
}
