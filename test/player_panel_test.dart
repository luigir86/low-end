// The Player's screen (RF-PLY-02, RF-PLY-03, RF-PLY-07, RF-PLY-16): the
// middle, the ring, the field and the messages, in the whole app with silent
// outputs.

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/rendering.dart'
    show RenderCustomPaint, debugOnProfilePaint, debugProfilePaintsEnabled;
import 'package:flutter/semantics.dart' show SemanticsAction, SemanticsNode;
import 'package:flutter/services.dart' show MethodChannel;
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
import 'package:low_end/audio/take_recorder.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/track_files.dart';
import 'package:low_end/audio/track_output.dart';
import 'package:low_end/features/player/clock_text.dart';
import 'package:low_end/features/player/passage_strip.dart';
import 'package:low_end/features/player/player_controller.dart';
import 'package:low_end/features/player/player_dial.dart';
import 'package:low_end/features/player/player_panel.dart';
import 'package:low_end/features/player/recording_controls.dart';
import 'package:low_end/features/player/ring_wave.dart';
import 'package:low_end/features/player/ring_window.dart';
import 'package:low_end/features/player/time_scale.dart';
import 'package:low_end/widgets/dial.dart';
import 'package:low_end/widgets/row_controls.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'material_ui_finders.dart';

const _song = TrackRef(uri: 'content://song', name: 'Blue Bossa.mp3');

class _Screen {
  _Screen(this.tester, this.scope, this.output, this.files);

  final WidgetTester tester;
  final AudioScope scope;
  final SilentTrackOutput output;
  final FakeTrackFiles files;

  PlayerController get player => scope.player;

  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }
}

Future<_Screen> _open(
  WidgetTester tester, {
  FakeTrackFiles? files,
  FakeTakeRecorder? recorder,
  Size size = const Size(1080, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final output = SilentTrackOutput();
  final chooser = files ?? FakeTrackFiles(next: _song);
  await tester.pumpWidget(
    LowEndApp(
      toneOutput: SilentToneOutput(),
      clickOutput: SilentClickOutput(),
      micInput: FakeMicInput(),
      trackOutput: output,
      trackFiles: chooser,
      takeRecorder: recorder,
      screenAwake: FakeScreenAwake(),
      settings: AppSettings()..rememberSection(AppSection.player),
    ),
  );
  await tester.pumpAndSettle();
  final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
  return _Screen(tester, scope, output, chooser);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({'seen_guide': true}));
  _recClockTests();
  _recPaints();

  final hub = find.byKey(const Key('playerHub'));

  testWidgets(
    'the three rows support discard, review, export and removal of takes',
    (tester) async {
      final screen = await _open(tester);
      final messenger = tester.binding.defaultBinaryMessenger;
      const takes = MethodChannel('low_end/takes');
      final exports = <String>[];
      final names = <Object?>[];
      messenger.setMockMethodCallHandler(takes, (call) async {
        exports.add(call.method);
        if (call.arguments is Map) names.add((call.arguments as Map)['name']);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(takes, null));
      await screen.player.open(_song);
      const at = Duration(seconds: 43);
      await screen.player.seek(at);
      await screen.settle();
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      await tester.tap(find.tooltip('Record'));
      await screen.settle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byKey(DialLayout.rowKeys.last), findsOneWidget);
      // The X while recording asks first; the recording goes on under the
      // question.
      await tester.tap(find.tooltip('Remove'));
      await screen.settle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Delete the recording?'), findsOneWidget);
      expect(find.tooltip('Stop'), findsOneWidget);
      // Delete in the colour of errors, readable on the dialog.
      final scheme = Theme.of(tester.element(find.byKey(deleteKey)))
          .colorScheme;
      final ink = tester
          .widget<TextButton>(find.byKey(deleteKey))
          .style!
          .foregroundColor!
          .resolve({})!;
      expect(ink, scheme.error);
      final back = scheme.surfaceContainerHigh;
      final hi = math.max(ink.computeLuminance(), back.computeLuminance());
      final lo = math.min(ink.computeLuminance(), back.computeLuminance());
      expect((hi + 0.05) / (lo + 0.05), greaterThanOrEqualTo(4.5));
      await tester.tap(find.byKey(deleteKey));
      await screen.settle();
      expect(screen.player.track, same(_song));
      expect(screen.player.position, at);
      await tester.tap(find.tooltip('Record'));
      await screen.settle();
      await tester.tap(find.tooltip('Stop'));
      await screen.settle();
      expect(screen.player.status, PlayerStatus.ready);
      expect(screen.player.isPlaying, isFalse);
      expect(screen.player.looping, isFalse);
      expect(screen.player.position, Duration.zero);
      // The track being studied stays the one remembered (RF-PLY-20).
      expect(screen.player.setup?.track, _song);
      await tester.tap(find.tooltip('Share'));
      await screen.settle();
      // The take is named after its number that day and the date (the one
      // discarded while recording took none), and the name can be changed
      // before it goes.
      final field = tester.widget<TextField>(
        find.byKey(TakeNameDialog.nameKey),
      );
      expect(
        field.controller!.text,
        matches(RegExp(r'^Take1_\d+_[a-z]+_\d{4}$')),
      );
      expect(find.text('.m4a'), findsOneWidget);
      await tester.enterText(find.byKey(TakeNameDialog.nameKey), 'Bass: line');
      await tester.tap(find.byKey(TakeNameDialog.confirmKey));
      await screen.settle();
      expect(exports, ['share']);
      expect(names, ['Bass_ line.m4a']);
      expect(screen.player.title, 'Bass_ line');
      // REC stays in its place, next to the take's own buttons.
      expect(find.tooltip('Record'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      // The X in the track field discards the take.
      expect(find.tooltip('Remove'), findsOneWidget);
      // The field gives the length of the take.
      expect(
        find.descendant(
          of: find.byKey(PlayerPanel.trackFieldKey),
          matching: find.text(clockText(screen.player.duration)),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(PlayerPanel.trackFieldKey));
      await screen.settle();
      await tester.tap(find.text('Cancel'));
      await screen.settle();
      expect(find.text('Temporary'), findsOneWidget);
      await tester.tap(find.tooltip('Save'));
      await screen.settle();
      // The name given for sharing is offered again.
      expect(find.text('Bass_ line'), findsOneWidget);
      await tester.tap(find.byKey(TakeNameDialog.confirmKey));
      await screen.settle();
      expect(exports, ['share', 'save']);
      expect(names, ['Bass_ line.m4a', 'Bass_ line.m4a']);
      expect(find.text('Saved'), findsOneWidget);
      expect(find.tooltip('Record'), findsOneWidget);
      final take = screen.player.track;
      await tester.tap(find.tooltip('Remove'));
      await screen.settle();
      // The track studied before the take comes back; a saved take goes
      // without a question.
      expect(find.byType(AlertDialog), findsNothing);
      expect(screen.player.track, _song);
      expect(screen.files.released, contains(take));
      expect(screen.files.released, isNot(contains(_song)));
      // A second X empties the Player, and the file is no longer
      // remembered.
      await tester.tap(find.tooltip('Remove'));
      await screen.settle();
      expect(screen.player.track, isNull);
      expect(screen.player.setup, isNull);
      expect(find.tooltip('Remove'), findsNothing);
      expect(find.text('Choose a track'), findsWidgets);
    },
  );

  testWidgets(
    'discard during a microphone prompt cannot start a late recording',
    (tester) async {
      final permission = Completer<bool>();
      final recorder = FakeTakeRecorder()..prompt = permission.future;
      final screen = await _open(tester, recorder: recorder);
      await screen.player.open(_song);
      await screen.settle();
      await tester.tap(find.tooltip('Record'));
      await screen.settle();
      await tester.tap(find.tooltip('Remove'));
      await screen.settle();
      await tester.tap(find.byKey(deleteKey));
      permission.complete(true);
      await screen.settle();
      expect(recorder.starts, 0);
      expect(screen.player.track, same(_song));
      expect(find.tooltip('Record'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    },
  );

  testWidgets('a take not saved goes only after a question: the X, REC and '
      'another track ask first', (tester) async {
    final screen = await _open(tester);
    await screen.player.open(_song);
    await screen.settle();
    await tester.tap(find.tooltip('Record'));
    await screen.settle();
    await tester.tap(find.tooltip('Stop'));
    await screen.settle();
    final take = screen.player.track;
    for (final target in [
      find.tooltip('Record'),
      find.tooltip('Remove'),
      find.byKey(PlayerPanel.trackFieldKey),
    ]) {
      await tester.tap(target);
      await screen.settle();
      expect(find.text('Delete the recording?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await screen.settle();
      expect(screen.player.track, same(take));
      expect(find.tooltip('Stop'), findsNothing);
    }
    await tester.tap(find.tooltip('Remove'));
    await screen.settle();
    await tester.tap(find.byKey(deleteKey));
    await screen.settle();
    expect(screen.player.track, _song);
    expect(screen.files.released, contains(take));
    // Nothing over the controls.
    expect(find.byKey(const Key('notice')), findsNothing);
  });

  testWidgets('Save and Share come only with a take, between the field and '
      'REC, and REC never moves', (tester) async {
    final screen = await _open(tester);
    final rec = find.byKey(PlayerPanel.recordKey);
    final place = tester.getRect(rec);
    RowButton button(Key key) => tester.widget<RowButton>(find.byKey(key));
    expect(find.byKey(saveKey), findsNothing);
    expect(find.byKey(shareKey), findsNothing);
    await screen.player.open(_song);
    await screen.settle();
    expect(find.byKey(saveKey), findsNothing);
    await tester.tap(rec);
    await screen.settle();
    expect(find.byKey(saveKey), findsNothing);
    expect(find.byKey(shareKey), findsNothing);
    expect(tester.getRect(find.byKey(const Key('takeStop'))), place);
    await tester.tap(find.byKey(const Key('takeStop')));
    await screen.settle();
    expect(button(saveKey).onPressed, isNotNull);
    expect(button(shareKey).onPressed, isNotNull);
    final field = tester.getRect(find.byType(InputDecorator).last);
    expect(tester.getRect(find.byKey(saveKey)).left, greaterThan(field.right));
    expect(tester.getRect(find.byKey(shareKey)).right, lessThan(place.left));
    expect(tester.getRect(rec), place);
  });

  testWidgets('while recording, nothing of the track under it is shown', (
    tester,
  ) async {
    final screen = await _open(tester);
    await screen.player.open(_song);
    screen.player.setSpeed(70);
    await screen.player.setLoop(
      const Duration(seconds: 10),
      const Duration(seconds: 20),
    );
    await screen.settle();
    expect(find.tooltip('Loop active'), findsOneWidget);
    expect(find.text('70%'), findsOneWidget);
    await tester.tap(find.tooltip('Record'));
    await screen.settle();
    PassageStrip strip() => tester.widget(find.byType(PassageStrip));
    expect(strip().empty, isTrue);
    expect(find.tooltip('Loop active'), findsNothing);
    expect(find.tooltip('Mark start'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    // Thrown away: the track is back as it was.
    await tester.tap(find.tooltip('Remove'));
    await screen.settle();
    await tester.tap(find.byKey(deleteKey));
    await screen.settle();
    expect(strip().empty, isFalse);
    expect(find.tooltip('Loop active'), findsOneWidget);
    expect(find.text('70%'), findsOneWidget);
  });

  testWidgets('the X empties the Player of a file', (tester) async {
    final screen = await _open(tester);
    expect(find.tooltip('Remove'), findsNothing);
    await screen.player.open(_song);
    screen.player.setSpeed(70);
    await screen.player.start();
    await screen.settle();
    await tester.tap(find.tooltip('Remove'));
    await screen.settle();
    expect(screen.player.track, isNull);
    expect(screen.player.isPlaying, isFalse);
    expect(screen.player.setup, isNull);
    expect(screen.files.released, contains(_song));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.tooltip('Remove'), findsNothing);
  });

  testWidgets('with no track the middle asks for one, and a touch opens the '
      'chooser', (tester) async {
    final screen = await _open(tester);
    expect(find.text('Choose a track'), findsWidgets);
    expect(find.byIcon(Icons.folder_open), findsOneWidget);
    expect(find.bySemanticsLabel('Choose a track'), findsWidgets);

    await tester.tap(hub);
    await screen.settle();
    expect(screen.files.picks, 1);
    expect(screen.player.status, PlayerStatus.ready);
    // The track opens but does not play by itself.
    expect(screen.player.isPlaying, isFalse);
    expect(
      find.descendant(of: hub, matching: find.byIcon(Icons.play_arrow)),
      findsNothing,
    );
    expect(find.text('/ 6:00'), findsOneWidget);
    expect(find.text('0:00'), findsOneWidget);
  });

  testWidgets('the middle shows title and artist only when the file has tags, '
      'and the duration below the clock (RF-PLY-02, RF-PLY-19)', (
    tester,
  ) async {
    final files = FakeTrackFiles(next: _song)
      ..tagsAnswer = (title: 'Blue Bossa', artist: 'Kenny Dorham');
    final screen = await _open(tester, files: files);
    await screen.player.pick();
    await screen.settle();
    // Each on its own line, the title above (RF-PLY-19).
    Finder inHub(String text) =>
        find.descendant(of: hub, matching: find.text(text));
    expect(inHub('Blue Bossa'), findsOneWidget);
    expect(inHub('Kenny Dorham'), findsOneWidget);
    expect(
      tester.getCenter(inHub('Blue Bossa')).dy,
      lessThan(tester.getCenter(inHub('Kenny Dorham')).dy),
    );
    expect(find.text('/ 6:00'), findsOneWidget);
    await tester.tap(hub);
    await screen.settle();
    // Playing, the hint is hidden; its line stays, so the clock keeps still.
    expect(find.text('Tap to start').hitTestable(), findsNothing);
    expect(inHub('Blue Bossa'), findsOneWidget);
    expect(inHub('Kenny Dorham'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('without tags the middle shows no title', (tester) async {
    final screen = await _open(tester);
    await screen.player.pick();
    await screen.settle();
    expect(screen.player.hasTags, isFalse);
    expect(
      find.descendant(of: hub, matching: find.text('Blue Bossa')),
      findsNothing,
    );
    expect(find.text('0:00'), findsOneWidget);
  });

  testWidgets('the field names the track and opens the chooser again', (
    tester,
  ) async {
    final screen = await _open(tester);
    expect(
      find.descendant(
        of: find.byKey(PlayerPanel.trackFieldKey),
        matching: find.text('Choose a track'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(PlayerPanel.trackFieldKey));
    await screen.settle();
    expect(screen.files.picks, 1);
    expect(
      find.descendant(
        of: find.byKey(PlayerPanel.trackFieldKey),
        matching: find.text('Blue Bossa'),
      ),
      findsOneWidget,
    );
    screen.files.next = const TrackRef(uri: 'content://b', name: 'Other.wav');
    await tester.tap(find.byKey(PlayerPanel.trackFieldKey));
    await screen.settle();
    expect(screen.player.title, 'Other');
  });

  testWidgets('the middle plays and pauses, and shows the clock', (
    tester,
  ) async {
    final screen = await _open(tester);
    await screen.player.open(_song);
    await screen.settle();

    await tester.tap(hub);
    await screen.settle();
    expect(screen.player.isPlaying, isTrue);
    expect(screen.output.playing, isTrue);
    expect(
      find.descendant(of: hub, matching: find.byIcon(Icons.pause)),
      findsNothing,
    );
    // Playing, the hint is hidden; its line stays, so the clock keeps still.
    expect(find.text('Tap to start').hitTestable(), findsNothing);
    expect(find.bySemanticsLabel('Pause'), findsWidgets);

    screen.output.advance(const Duration(seconds: 72));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('1:12'), findsOneWidget);

    await tester.tap(hub);
    await screen.settle();
    expect(screen.player.isPlaying, isFalse);
    expect(
      find.descendant(of: hub, matching: find.byIcon(Icons.play_arrow)),
      findsNothing,
    );
    expect(find.text('/ 6:00'), findsOneWidget);
    // The position stays.
    expect(find.text('1:12'), findsOneWidget);
    // Paused, the middle says what touching does, as the other dials do.
    expect(
      find.descendant(of: hub, matching: find.text('Tap to start')),
      findsOneWidget,
    );
  });

  testWidgets('playing, the playheads are drawn when they move a pixel, '
      'not every frame', (tester) async {
    final screen = await _open(tester);
    await screen.player.open(_song);
    await screen.settle();
    await tester.tap(hub);
    await screen.settle();
    expect(screen.player.isPlaying, isTrue);

    var paints = 0;
    debugProfilePaintsEnabled = true;
    debugOnProfilePaint = (object) {
      final name = object is RenderCustomPaint
          ? '${object.painter.runtimeType}'
          : '';
      if (name.contains('Playhead') || name.contains('Cursor')) paints++;
    };
    addTearDown(() {
      debugProfilePaintsEnabled = false;
      debugOnProfilePaint = null;
    });
    // A second of a six-minute track, in 60 frames: the dial's edge is
    // about a thousand pixels long, so the point goes about three pixels.
    for (var i = 0; i < 60; i++) {
      screen.output.advance(const Duration(microseconds: 16667));
      await tester.pump(const Duration(microseconds: 16667));
    }
    expect(paints, greaterThan(0));
    expect(paints, lessThan(30));
  });

  testWidgets('a touch on the ring moves the listening point', (tester) async {
    final screen = await _open(tester);
    await screen.player.open(_song);
    await screen.settle();

    final dial = tester.getRect(find.byKey(DialLayout.dialKey));
    // 3 o'clock, on the ring: a quarter of six minutes.
    await tester.tapAt(dial.center + Offset(dial.width * 0.4, 0));
    await screen.settle();
    expect(screen.player.position, const Duration(seconds: 90));
    // 6 o'clock: half.
    await tester.tapAt(dial.center + Offset(0, dial.height * 0.4));
    await screen.settle();
    expect(screen.player.position, const Duration(minutes: 3));
    // The middle is the button's: it does not seek.
    await tester.tapAt(dial.center + Offset(dial.width * 0.1, 0));
    await screen.settle();
    expect(screen.player.position, const Duration(minutes: 3));
    expect(screen.player.isPlaying, isTrue);
  });

  testWidgets('a touch on the ring with no track does nothing', (tester) async {
    final screen = await _open(tester);
    final dial = tester.getRect(find.byKey(DialLayout.dialKey));
    await tester.tapAt(dial.center + Offset(dial.width * 0.4, 0));
    await screen.settle();
    expect(screen.files.picks, 0);
    expect(screen.player.status, PlayerStatus.empty);
  });

  testWidgets('a file that cannot be opened is said, and the Player is empty', (
    tester,
  ) async {
    final screen = await _open(tester);
    screen.output.failWith = TrackOpenException(TrackProblem.unreadable);
    await tester.tap(hub);
    await screen.settle();
    expect(find.text("This file can’t be opened."), findsOneWidget);
    expect(find.byIcon(Icons.folder_open), findsOneWidget);

    screen.output.failWith = TrackOpenException(TrackProblem.missing);
    await tester.tap(hub);
    await screen.settle();
    expect(find.text('The file is no longer available.'), findsOneWidget);

    // A good one clears the message.
    await tester.tap(hub);
    await screen.settle();
    expect(find.text('The file is no longer available.'), findsNothing);
  });

  testWidgets('the ring is a slider for screen readers, in steps of ten '
      'seconds, and does not announce the time by itself', (tester) async {
    final handle = tester.ensureSemantics();
    final screen = await _open(tester);
    await screen.player.open(_song);
    await screen.settle();
    await screen.player.seek(const Duration(seconds: 72));
    await screen.settle();

    final slider = find.bySemanticsLabel('Track');
    expect(
      tester.getSemantics(slider.first),
      matchesSemantics(
        label: 'Track',
        value: '1:12 of 6:00',
        increasedValue: '1:22 of 6:00',
        decreasedValue: '1:02 of 6:00',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
        hasEnabledState: true,
        isEnabled: true,
        isSlider: true,
        hasTapAction: false,
      ),
    );
    tester.semantics.increase(
      find.semantics.byAction(SemanticsAction.increase),
    );
    await screen.settle();
    expect(screen.player.position, const Duration(seconds: 82));
    tester.semantics.decrease(
      find.semantics.byAction(SemanticsAction.increase),
    );
    tester.semantics.decrease(
      find.semantics.byAction(SemanticsAction.increase),
    );
    await screen.settle();
    expect(screen.player.position, const Duration(seconds: 62));

    // Playing, the value is not rewritten every second.
    await screen.player.start();
    await screen.settle();
    final before = tester.getSemantics(slider.first).value;
    screen.output.advance(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getSemantics(slider.first).value, before);
    handle.dispose();
  });

  testWidgets('it fits a narrow phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final screen = await _open(tester, size: const Size(840, 1600));
    await screen.player.open(_song);
    await screen.settle();
    expect(tester.takeException(), isNull);
  });

  group('the wave in the ring (RF-PLY-03, RF-PLY-15)', () {
    Finder waves() => find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter.runtimeType.toString() == 'RingWave',
    );

    testWidgets('rests until the file is read, then fills in, and a track '
        'with none still plays', (tester) async {
      final screen = await _open(tester);
      RingWave wave() =>
          tester.widget<CustomPaint>(waves()).painter! as RingWave;
      // No track: the ring's edges, with no wave in them.
      expect(wave().peaks, isNull);
      expect(wave().edge, isNotNull);
      await screen.player.open(_song);
      await screen.settle();
      // Ready, nothing read yet: the wave of the track, no wave in the ring yet.
      expect(wave().peaks, same(screen.player.peaks));
      expect(screen.player.peaks!.length, 0);

      final stream = screen.files.peakStreams.last;
      stream.add(Uint16List.fromList([for (var i = 0; i < 3000; i++) i * 10]));
      await tester.pump();
      await screen.settle();
      expect(screen.player.peaks!.length, greaterThan(0));
      stream.add(
        Uint16List.fromList([for (var i = 0; i < 3000; i++) 30000 - i * 10]),
      );
      await stream.close();
      await screen.settle();
      expect(screen.player.peaks!.complete, isTrue);

      // Another track: a new wave, from nothing.
      screen.files.next = const TrackRef(uri: 'content://b', name: 'Other.wav');
      await screen.player.pick();
      await screen.settle();
      expect(screen.player.peaks!.length, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a track whose wave cannot be read plays all the same', (
      tester,
    ) async {
      final screen = await _open(tester);
      await screen.player.open(_song);
      await screen.settle();
      screen.files.peakStreams.last.addError(StateError('no wave'));
      await screen.settle();
      await tester.tap(find.byKey(const Key('playerHub')));
      await screen.settle();
      expect(screen.player.isPlaying, isTrue);
      expect(find.text('0:00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the playhead is a line across the ring, only for a track', (
      tester,
    ) async {
      final screen = await _open(tester);
      bool playhead() => tester.any(
        find.byWidgetPredicate(
          (w) =>
              w is CustomPaint &&
              w.painter.runtimeType.toString() == '_PlayheadPainter',
        ),
      );
      expect(playhead(), isFalse);
      await screen.player.open(_song);
      await screen.settle();
      expect(playhead(), isTrue);
    });
  });

  group('the flags and the passage (RF-PLY-08 to RF-PLY-12, RF-PLY-18)', () {
    const a = Duration(minutes: 1), b = Duration(minutes: 2);
    final whole = RingWindow.whole(const Duration(minutes: 6));

    bool enabled(WidgetTester tester, Key key) =>
        tester
            .widget<ButtonStyleButton>(
              find.descendant(
                of: find.byKey(key),
                matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
              ),
            )
            .onPressed !=
        null;

    Rect dialRect(WidgetTester tester) =>
        tester.getRect(find.byKey(DialLayout.dialKey));

    Offset ring(WidgetTester tester, double dx, double dy) {
      final dial = dialRect(tester);
      return dial.center + Offset(dial.width * dx, dial.height * dy);
    }

    Future<_Screen> track(WidgetTester tester) async {
      final screen = await _open(tester);
      await screen.player.open(_song);
      await screen.settle();
      return screen;
    }

    testWidgets('with no track the controls are off', (tester) async {
      final screen = await _open(tester);
      expect(enabled(tester, PlayerPanel.loopSwitchKey), isFalse);
      expect(find.byKey(PlayerPanel.messageKey), findsNothing);
      await tester.tap(find.byKey(PlayerPanel.speedFieldKey));
      await screen.settle();
      expect(find.text('85%'), findsNothing);
    });

    testWidgets('two taps capture a passage; the dial and button stay put', (
      tester,
    ) async {
      final screen = await track(tester);
      final dial = dialRect(tester);
      final button = find.byKey(PlayerPanel.loopSwitchKey);
      final center = tester.getCenter(button);
      expect(find.byKey(PassageStrip.stripKey), findsOneWidget);
      // Always in its place, off until a flag is set.
      expect(enabled(tester, PlayerPanel.newPassageKey), isFalse);
      await screen.player.seek(a);
      await tester.tap(find.tooltip('Mark start'));
      await screen.settle();
      expect(screen.player.loopStart, a);
      await screen.player.seek(b);
      await tester.tap(find.tooltip('Mark end'));
      await screen.settle();
      expect(screen.player.loopEnd, b);
      await tester.tap(find.tooltip('Loop active'));
      await screen.settle();
      expect(screen.player.looping, isFalse);
      expect(screen.player.loopStart, a);
      await tester.tap(find.tooltip('Resume loop'));
      await screen.settle();
      expect(screen.player.looping, isTrue);
      expect(dialRect(tester), dial);
      expect(tester.getCenter(button), center);
      await tester.tap(find.tooltip('Clear A and B'));
      await screen.settle();
      expect(screen.player.loopStart, isNull);
      expect(screen.player.loopEnd, isNull);
      expect(find.tooltip('Mark start'), findsOneWidget);
    });

    testWidgets('dragging a pole of the strip moves that flag, without '
        'changing section', (tester) async {
      final screen = await track(tester);
      await screen.player.setLoop(a, b);
      await screen.settle();
      final strip = tester.getRect(find.byKey(PassageStrip.stripKey));
      // The window is the passage with a quarter of its length each side:
      // A at a fifth of the way and B at four fifths of the inner width.
      final inner = strip.width - 2 * PassageStrip.margin;
      final startX =
          strip.left +
          PassageStrip.margin +
          inner *
              RingWindow.passage(
                a,
                b,
                const Duration(minutes: 6),
              ).fractionOf(a);
      final from = Offset(startX, strip.center.dy);
      final gesture = await tester.startGesture(from);
      await tester.pump();
      for (var i = 1; i <= 6; i++) {
        await gesture.moveTo(from + Offset(i * 8.0, 0));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await gesture.up();
      await screen.settle();
      expect(screen.scope.navigation.section, AppSection.player);
      expect(screen.player.loopStart! > a, isTrue);
      expect(screen.player.loopEnd, b);
      expect(screen.player.activeEdge, LoopEdge.start);
    });

    testWidgets('a pole held against the end of the strip widens it and '
        'goes past the passage', (tester) async {
      final screen = await track(tester);
      await screen.player.setLoop(a, b);
      await screen.settle();
      final strip = tester.getRect(find.byKey(PassageStrip.stripKey));
      final window = RingWindow.passage(a, b, const Duration(minutes: 6));
      final inner = strip.width - 2 * PassageStrip.margin;
      final from = Offset(
        strip.left + PassageStrip.margin + inner * window.fractionOf(b),
        strip.center.dy,
      );
      final gesture = await tester.startGesture(from);
      await tester.pump();
      final edge = Offset(strip.right - 4, strip.center.dy);
      for (var i = 1; i <= 8; i++) {
        await gesture.moveTo(Offset.lerp(from, edge, i / 8)!);
        await tester.pump(const Duration(milliseconds: 20));
      }
      // Held there for a second: the strip and B go on to the right.
      for (var i = 0; i < 60; i++) {
        await tester.pump(PassageStrip.pushTick);
      }
      await gesture.up();
      await screen.settle();
      expect(screen.scope.navigation.section, AppSection.player);
      expect(screen.player.loopEnd! > window.to, isTrue);
      expect(screen.player.loopStart, a);
    });

    testWidgets('A and B are grips on the ring: dragged round, the flag '
        'follows, past the strip', (tester) async {
      final screen = await track(tester);
      await screen.player.setLoop(a, b);
      await screen.settle();
      final dial = dialRect(tester);
      final geometry = PlayerDialGeometry(dial.size);
      Offset at(Duration time) {
        final angle = whole.angleOf(time);
        return dial.topLeft +
            geometry.center +
            Offset(math.sin(angle), -math.cos(angle)) *
                (geometry.ringOuter - gripRadius(geometry));
      }

      final gesture = await tester.startGesture(at(b));
      await tester.pump();
      const target = Duration(minutes: 3);
      for (var i = 1; i <= 10; i++) {
        await gesture.moveTo(
          at(b + Duration(microseconds: (target - b).inMicroseconds * i ~/ 10)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      await gesture.up();
      await screen.settle();
      expect(screen.scope.navigation.section, AppSection.player);
      expect(screen.player.loopStart, a);
      expect(
        (screen.player.loopEnd! - target).inMilliseconds.abs(),
        lessThan(1500),
      );
      // A touch on a grip makes it the flag the strip moves.
      await tester.tapAt(at(a));
      await screen.settle();
      expect(screen.player.activeEdge, LoopEdge.start);
      expect(screen.player.loopStart, a);
    });

    testWidgets('A and B close together: both grips seen and taken', (
      tester,
    ) async {
      final screen = await track(tester);
      final close = a + const Duration(seconds: 1);
      await screen.player.setLoop(a, close);
      await screen.settle();
      final dial = dialRect(tester);
      final geometry = PlayerDialGeometry(dial.size);
      Offset at(LoopEdge edge) =>
          dial.topLeft +
          gripCentre(
            geometry,
            whole,
            edge,
            time: edge == LoopEdge.start ? a : close,
            other: edge == LoopEdge.start ? close : a,
          );
      final r = gripRadius(geometry);
      expect(
        (at(LoopEdge.start) - at(LoopEdge.end)).distance,
        greaterThanOrEqualTo(2 * r + 2),
      );
      // A stays on the ring, nearer the middle.
      expect(
        (at(LoopEdge.start) - dial.topLeft - geometry.center).distance - r,
        greaterThanOrEqualTo(geometry.ringInner),
      );
      await tester.tapAt(at(LoopEdge.start));
      await screen.settle();
      expect(screen.player.activeEdge, LoopEdge.start);
      await tester.tapAt(at(LoopEdge.end));
      await screen.settle();
      expect(screen.player.activeEdge, LoopEdge.end);
      expect(screen.player.loopStart, a);
      expect(screen.player.loopEnd, close);
    });

    testWidgets(
      'the passage button is a switch: bronze edge until the loop is on',
      (tester) async {
        final screen = await track(tester);
        final button = find.byKey(PlayerPanel.loopSwitchKey);
        expect(
          find.descendant(of: button, matching: find.byType(FilledButton)),
          findsOneWidget,
        );
        LetterBadge flag() => tester.widget<LetterBadge>(
          find.descendant(of: button, matching: find.byType(LetterBadge)),
        );
        RowButton look() => tester.widget<RowButton>(button);
        ButtonStyle style() => tester
            .widget<FilledButton>(
              find.descendant(of: button, matching: find.byType(FilledButton)),
            )
            .style!;
        Color? fill() => style().backgroundColor!.resolve({});
        Color? edge() => style().side?.resolve({})?.color;
        final colors = LowEndColors.of(tester.element(button));
        // Nothing marked: only the edge, in the colour of what can be touched.
        expect(flag().letter, 'A');
        expect(fill(), Colors.transparent);
        expect(edge(), colors.pressFill);
        await tester.tap(find.tooltip('Mark start'));
        await screen.settle();
        // A marked, B to come: the same bronze edge, only the letter changes;
        // ivory is only for the loop that is on.
        expect(flag().letter, 'B');
        expect(fill(), Colors.transparent);
        expect(edge(), colors.pressFill);
        expect(look().toggled, isNull);
        await screen.player.setLoop(a, b);
        await screen.settle();
        expect(fill(), colors.activeFill);
        expect(look().toggled, isTrue);
        await tester.tap(button);
        await screen.settle();
        expect(fill(), Colors.transparent);
        expect(edge(), colors.pressFill);
        expect(look().toggled, isFalse);
      },
    );

    testWidgets('the letter is painted, not erased: no clear layer', (
      tester,
    ) async {
      // A glyph erased with BlendMode.clear in a layer cleared its whole box
      // on the phone: a square in the circle instead of A or B.
      await track(tester);
      final badge = find.descendant(
        of: find.byType(LetterBadge),
        matching: find.byType(CustomPaint),
      );
      final paint = tester.renderObject(badge);
      final circleThenLetter = paints
        ..circle()
        ..paragraph();
      expect(paint, circleThenLetter);
      expect(paint, paintsExactlyCountTimes(#saveLayer, 0));
    });

    testWidgets('a touch on a pole makes that flag the active one', (
      tester,
    ) async {
      final screen = await track(tester);
      await screen.player.setLoop(a, b);
      await screen.settle();
      expect(screen.player.activeEdge, LoopEdge.end);
      final strip = tester.getRect(find.byKey(PassageStrip.stripKey));
      final inner = strip.width - 2 * PassageStrip.margin;
      await tester.tapAt(
        Offset(
          strip.left +
              PassageStrip.margin +
              inner *
                  RingWindow.passage(
                    a,
                    b,
                    const Duration(minutes: 6),
                  ).fractionOf(a),
          strip.center.dy,
        ),
      );
      await screen.settle();
      expect(screen.player.activeEdge, LoopEdge.start);
      expect(screen.player.loopStart, a);
    });

    testWidgets('a touch elsewhere on the strip moves the listening point, '
        'and outside the passage turns the loop off', (tester) async {
      final screen = await track(tester);
      await screen.player.setLoop(a, b);
      await screen.settle();
      final strip = tester.getRect(find.byKey(PassageStrip.stripKey));
      final inner = strip.width - 2 * PassageStrip.margin;
      await tester.tapAt(
        Offset(strip.left + PassageStrip.margin + inner * 0.5, strip.center.dy),
      );
      await screen.settle();
      expect(screen.player.position.inMilliseconds, closeTo(90000, 2000));
      expect(screen.player.looping, isTrue);
      await tester.tapAt(
        Offset(strip.left + PassageStrip.margin + 2, strip.center.dy),
      );
      await screen.settle();
      expect(screen.player.looping, isFalse);
    });

    testWidgets('the strip holds at a narrow phone and at twice the text', (
      tester,
    ) async {
      final screen = await _open(tester, size: const Size(840, 1800));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await screen.player.open(_song);
      await screen.settle();
      await screen.player.setLoop(a, b);
      await screen.settle();
      expect(find.byKey(PassageStrip.stripKey), findsOneWidget);
      expect(tester.takeException(), isNull);
      final strip = tester.getRect(find.byKey(PassageStrip.stripKey));
      expect(strip.height, greaterThanOrEqualTo(PassageStrip.height));
      expect(strip.width, lessThanOrEqualTo(420));
    });

    testWidgets('a swipe on the strip away from the poles changes section', (
      tester,
    ) async {
      final screen = await track(tester);
      await screen.player.setLoop(a, b);
      await screen.settle();
      final strip = tester.getRect(find.byKey(PassageStrip.stripKey));
      await tester.flingFrom(
        Offset(strip.left + strip.width * 0.5, strip.center.dy),
        const Offset(400, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(screen.scope.navigation.section, AppSection.harmony);
      expect(screen.player.loopStart, a);
    });

    testWidgets('the strip has a slider for each flag, a tenth of a second '
        'a step', (tester) async {
      final screen = await track(tester);
      await screen.player.setLoop(a, b);
      await screen.settle();
      final handle = tester.ensureSemantics();
      expect(find.bySemanticsLabel('Start 1:00.00'), findsOneWidget);
      expect(find.bySemanticsLabel('End 2:00.00'), findsOneWidget);
      final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
      SemanticsNode? node;
      void visit(SemanticsNode n) {
        if (n.label == 'End 2:00.00') node = n;
        n.visitChildren((c) {
          visit(c);
          return true;
        });
      }

      visit(owner.rootSemanticsNode!);
      owner.performAction(node!.id, SemanticsAction.increase);
      await tester.pump();
      expect(screen.player.loopEnd, b + const Duration(milliseconds: 100));
      handle.dispose();
    });

    testWidgets('a file that fails is said in the same line, as an error', (
      tester,
    ) async {
      final screen = await _open(tester);
      screen.output.failWith = TrackOpenException(TrackProblem.missing);
      await tester.tap(hub);
      await screen.settle();
      final text = tester.widget<Text>(find.byKey(PlayerPanel.messageKey));
      expect(text.data, 'The file is no longer available.');
      expect(
        text.style?.color,
        Theme.of(tester.element(find.byKey(PlayerPanel.messageKey)))
            .colorScheme
            .error,
      );
    });

    testWidgets('the speed field offers a short list of speeds', (
      tester,
    ) async {
      final screen = await track(tester);
      expect(
        find.descendant(
          of: find.byKey(PlayerPanel.speedFieldKey),
          matching: find.text('100%'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(PlayerPanel.speedFieldKey));
      await screen.settle();
      for (final p in PlayerPanel.speedChoices) {
        expect(find.text('$p%'), findsWidgets);
      }
      await tester.tap(find.text('70%'));
      await screen.settle();
      expect(screen.player.speed, 70);
      expect(screen.output.speed, 0.7);
      // Away from 100% the value is in the accent, to be noticed.
      final value = tester.widget<Text>(
        find.descendant(
          of: find.byKey(PlayerPanel.speedFieldKey),
          matching: find.text('70%'),
        ),
      );
      expect(
        value.style?.color,
        LowEndColors.of(tester.element(find.text('70%'))).pressFill,
      );
    });

    testWidgets('the last row is the track field alone', (tester) async {
      final screen = await track(tester);
      expect(find.byKey(PlayerPanel.trackFieldKey), findsOneWidget);
      final field = tester.getRect(find.byKey(PlayerPanel.trackFieldKey));
      final speed = tester.getRect(find.byKey(PlayerPanel.speedFieldKey));
      expect(field.top, greaterThan(speed.bottom));
      expect(screen.player.title, 'Blue Bossa');
    });

    testWidgets('a swipe that does not start on a flag changes section, '
        'also with a passage marked', (tester) async {
      final screen = await track(tester);
      await screen.player.setLoop(a, b);
      await screen.settle();
      await tester.flingFrom(ring(tester, 0, -0.4), const Offset(400, 0), 1000);
      await tester.pumpAndSettle();
      expect(screen.scope.navigation.section, AppSection.harmony);
      expect(screen.player.loopStart, a);
      expect(screen.player.loopEnd, b);
    });

    testWidgets('holding the ring does nothing any more', (tester) async {
      final screen = await track(tester);
      final slide = await tester.startGesture(ring(tester, 0.4, 0));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await slide.moveTo(ring(tester, 0, 0.4));
      await tester.pump();
      await slide.up();
      await screen.settle();
      expect(screen.player.hasLoop, isFalse);
      expect(screen.player.loopStart, isNull);
    });

    testWidgets('the ring is always the whole track', (tester) async {
      final screen = await track(tester);
      RingWindow shown() =>
          (tester
                      .widget<CustomPaint>(
                        find.byWidgetPredicate(
                          (w) => w is CustomPaint && w.painter is RingWave,
                        ),
                      )
                      .painter!
                  as RingWave)
              .window;
      expect(shown(), whole);
      await screen.player.setLoop(a, b);
      await screen.settle();
      expect(shown(), whole);
    });
  });
}

void _recClockTests() {
  testWidgets('the clock in the middle stays put when a take is done', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'seen_guide': true});
    final screen = await _open(tester);
    await tester.tap(find.tooltip('Record'));
    await screen.settle();
    Rect clock() => tester.getRect(
      find.descendant(
        of: find.byKey(DialLayout.dialKey).hitTestable(),
        matching: find.textContaining(RegExp(r'^\d+:\d\d$')),
      ),
    );
    final recording = clock();
    expect(
      find.descendant(
        of: find.byKey(DialLayout.dialKey).hitTestable(),
        matching: find.text('/ 1:00:00'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.tooltip('Stop'));
    await screen.settle();
    expect(screen.player.status, PlayerStatus.ready);
    expect(clock().center.dy, closeTo(recording.center.dy, 0.5));
  });
}

void _recPaints() {
  // While recording, the clock in the field changes every second: it is
  // painted alone, not the rows round it.
  testWidgets('recording paints little', (tester) async {
    SharedPreferences.setMockInitialValues({'seen_guide': true});
    final screen = await _open(tester);
    await tester.tap(find.tooltip('Record'));
    await screen.settle();
    var paints = 0;
    debugProfilePaintsEnabled = true;
    debugOnProfilePaint = (_) => paints++;
    addTearDown(() {
      debugProfilePaintsEnabled = false;
      debugOnProfilePaint = null;
    });
    for (var i = 0; i < 180; i++) {
      await tester.pump(const Duration(microseconds: 16667));
    }
    debugProfilePaintsEnabled = false;
    debugOnProfilePaint = null;
    // About 560 with the rows and the clocks on layers of their own; some
    // 750 when each second of the take painted the rows again.
    expect(paints, greaterThan(0));
    expect(paints, lessThan(600));
    await tester.tap(find.tooltip('Stop'));
    await screen.settle();
  });
}
