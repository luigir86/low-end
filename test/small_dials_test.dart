// The dials on small screens (a small phone, a phone's browser with its bars,
// a phone on its side) and with large text: a touch goes to the control it
// falls on, and the tuner's words stay readable (RNF-UX-03).

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/track_files.dart';
import 'package:low_end/audio/track_output.dart';
import 'package:low_end/features/player/player_controller.dart';
import 'package:low_end/features/player/player_dial.dart';
import 'package:low_end/features/player/time_scale.dart';
import 'package:low_end/features/tuner/tuner_tuning.dart';
import 'package:low_end/widgets/dial.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _sizes = [
  Size(360, 640),
  Size(375, 548),
  Size(375, 600),
  Size(375, 620),
  Size(412, 915),
  Size(800, 360),
];

const _song = TrackRef(uri: 'content://song', name: 'Blue Bossa.mp3');

Future<(AudioScope, FakeMicInput)> _open(
  WidgetTester tester,
  AppSection section,
  Size size, {
  String lang = 'en',
  double scale = 1,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.view.padding = const FakeViewPadding(top: 48, bottom: 48);
  tester.platformDispatcher.localesTestValue = [Locale(lang)];
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final mic = FakeMicInput();
  await tester.pumpWidget(
    LowEndApp(
      toneOutput: SilentToneOutput(),
      clickOutput: SilentClickOutput(),
      micInput: mic,
      trackOutput: SilentTrackOutput(),
      trackFiles: FakeTrackFiles(next: _song),
      settings: AppSettings()
        ..rememberSection(section)
        ..setTunerInstrument(TunerTuning.guitar),
    ),
  );
  await tester.pumpAndSettle();
  return (AudioScope.of(tester.element(find.byType(HomeShell))), mic);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// [angle] is from the top, clockwise.
Offset _on(Rect dial, double angle, double radius) =>
    dial.center + Offset(math.sin(angle), -math.cos(angle)) * radius;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'seen_guide': true}));

  for (final size in _sizes) {
    final name = '${size.width.round()}x${size.height.round()}';

    testWidgets('Harmony: a touch on a note never plays its neighbour, $name', (
      tester,
    ) async {
      final (scope, _) = await _open(tester, AppSection.harmony, size);
      final harmony = scope.harmony;
      final rect = tester.getRect(find.byKey(DialLayout.dialKey).first);
      final dial = DialGeometry(rect.size);
      const step = math.pi / 6;
      // The note of each segment, from a touch on its middle.
      final notes = <int>[];
      for (var i = 0; i < 12; i++) {
        await tester.tapAt(rect.topLeft + dial.ringPoint(i * step));
        await tester.pump(const Duration(milliseconds: 50));
        notes.add(harmony.music.pitchClass);
      }
      expect(notes.toSet(), hasLength(12));
      var played = 0;
      for (var i = 0; i < 12; i++) {
        for (final side in [-1, 1]) {
          for (final depth in [0.1, 0.5, 0.9]) {
            // From the note across the dial, so that a wrong one is told
            // from none.
            final far = (i + 6) % 12;
            await tester.tapAt(rect.topLeft + dial.ringPoint(far * step));
            await tester.pump(const Duration(milliseconds: 50));
            final before = harmony.music.pitchClass;
            // Near the segment's end, 3 degrees from the neighbour's.
            await tester.tapAt(
              _on(
                rect,
                (i + side * 0.4) * step,
                dial.ringInner + dial.ringWidth * depth,
              ),
            );
            await tester.pump(const Duration(milliseconds: 50));
            final now = harmony.music.pitchClass;
            expect(
              now,
              anyOf(notes[i], before),
              reason: 'segment $i, side $side, depth $depth',
            );
            if (now == notes[i]) played++;
          }
        }
      }
      // Most of these edges do play: the touch is not simply lost.
      expect(played, greaterThan(36));
    });

    testWidgets('Player: the whole target of a grip takes the grip, $name', (
      tester,
    ) async {
      final (scope, _) = await _open(tester, AppSection.player, size);
      final player = scope.player;
      await player.open(_song);
      await _settle(tester);
      final a = player.duration * 0.25, b = player.duration * 0.5;
      await player.setLoop(a, b);
      await _settle(tester);
      final rect = tester.getRect(find.byKey(const Key('playerRing')));
      final dial = PlayerDialGeometry(rect.size);
      final grip = dial.ringOuter - gripRadius(dial);
      for (final (edge, angle) in [
        (LoopEdge.start, math.pi / 2),
        (LoopEdge.end, math.pi),
      ]) {
        // Towards the middle, where the hub used to cover the grip.
        await tester.tapAt(_on(rect, angle, grip - PlayerDial.gripReach + 1));
        await _settle(tester);
        expect(player.isPlaying, isFalse, reason: '$edge');
        expect(player.activeEdge, edge);
      }
      // The middle still plays.
      await tester.tapAt(rect.center);
      await tester.pump(const Duration(milliseconds: 50));
      expect(player.isPlaying, isTrue);
      await tester.tapAt(rect.center);
      await _settle(tester);
    });
  }

  group("the tuner's words", () {
    setUpAll(() async {
      // The app's own font: the test font is much wider.
      Future<ByteData> font(String file) async =>
          ByteData.sublistView(await File('assets/fonts/$file').readAsBytes());
      await (FontLoader('Edwin')
            ..addFont(font('Edwin-Roman.otf'))
            ..addFont(font('Edwin-Bold.otf')))
          .load();
    });

    /// How tall the letters of the text with [part] in it are on screen, in
    /// dp of font size, and where it is.
    (double, Rect) shown(WidgetTester tester, String part) {
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const Key('tunerHub')),
          matching: find.textContaining(part, findRichText: true),
        ),
      );
      final at = text.localToGlobal(Offset.zero);
      final rect = Rect.fromPoints(
        at,
        text.localToGlobal(text.size.bottomRight(Offset.zero)),
      );
      final font = text.textScaler.scale(text.text.style!.fontSize!);
      return (font * rect.width / text.size.width, rect);
    }

    for (final size in _sizes) {
      for (final lang in ['it', 'fr', 'de']) {
        for (final scale in [1.0, 1.3, 2.0]) {
          testWidgets('${size.width.round()}x${size.height.round()} $lang '
              'text x$scale', (tester) async {
            final (scope, mic) = await _open(
              tester,
              AppSection.tuner,
              size,
              lang: lang,
              scale: scale,
            );
            if (!scope.tuner.isListening) {
              await tester.tap(find.byKey(const Key('tunerHub')));
              await tester.pump(const Duration(milliseconds: 300));
            }
            // The guitar's D string, 24 cents flat.
            final hz = 146.83 * math.pow(2, -24 / 1200);
            for (var chunk = 0; chunk < 8; chunk++) {
              mic.add(
                Float64List.fromList([
                  for (var i = chunk * 1600; i < (chunk + 1) * 1600; i++)
                    0.3 * math.sin(2 * math.pi * hz * i / 16000),
                ]),
              );
              await tester.pump();
            }
            await tester.pump(const Duration(milliseconds: 300));
            final (verdict, at) = shown(tester, '−24');
            final (hertz, _) = shown(tester, 'Hz');
            expect(verdict, greaterThan(9));
            expect(hertz, greaterThan(9));
            // Inside the hub, not over the strobe.
            final hub = tester.getRect(find.byKey(const Key('tunerHub')));
            for (final corner in [at.centerLeft, at.centerRight]) {
              expect(
                (corner - hub.center).distance,
                lessThanOrEqualTo(hub.width / 2),
              );
            }
          });
        }
      }
    }
  });
}
