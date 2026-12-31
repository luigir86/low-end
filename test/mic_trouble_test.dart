// Why the microphone does not listen, said in the right words, and a quick
// stop and start that does not lose it (the web app).

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/mic_trouble.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/tuner/tuner_controller.dart';
import 'package:low_end/features/tuner/tuner_panel.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A microphone that fails with [trouble], as a browser words it, while set.
class _TroubledMic extends FakeMicInput {
  Object? trouble;

  @override
  Future<bool> requestPermission() async =>
      trouble == null ? true : throw trouble!;
}

/// A recorder that takes its time to stop, noting what is asked of it.
class _SlowRecorder implements AudioRecorder {
  final asked = <String>[];
  final stopped = Completer<String?>();

  @override
  Future<bool> hasPermission({bool request = true}) async => true;

  @override
  Future<Stream<Uint8List>> startStream(RecordConfig config) async {
    asked.add('start');
    return const Stream<Uint8List>.empty();
  }

  @override
  Future<String?> stop() async {
    asked.add('stop');
    await stopped.future;
    asked.add('stopped');
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('the browsers\' errors, by their names', () {
    expect(
      MicTrouble.of('NotFoundError: Requested device not found'),
      MicTrouble.missing,
    );
    expect(
      MicTrouble.of('NotReadableError: Could not start audio source'),
      MicTrouble.busy,
    );
    expect(
      MicTrouble.of('NotAllowedError: Permission denied'),
      MicTrouble.denied,
    );
    expect(MicTrouble.of(StateError('no plugin')), isNull);
  });

  test('a start just after a stop waits for it', () async {
    final session = <bool>[];
    final recorder = _SlowRecorder();
    final mic = RecordMicInput(
      recorder: recorder,
      session: ({required bool listening}) => session.add(listening),
    );
    await mic.start(16000);
    final stop = mic.stop();
    final start = mic.start(16000);
    await Future<void>.delayed(Duration.zero);
    expect(recorder.asked, ['start', 'stop']);
    recorder.stopped.complete();
    await stop;
    await start;
    expect(recorder.asked, ['start', 'stop', 'stopped', 'start']);
    // The session stays with the microphone that listens now.
    expect(session.last, isTrue);
  });

  test('a call that takes the microphone ends its stream', () async {
    final call = StreamController<void>.broadcast();
    // A microphone held by a call may not answer to being let go.
    final microphone = StreamController<int>(
      onCancel: () => Completer<void>().future,
    );
    final heard = <int>[];
    var ended = false;
    endedBy(
      microphone.stream,
      call.stream,
    ).listen(heard.add, onDone: () => ended = true);
    microphone.add(1);
    await pumpEventQueue();
    expect(heard, [1]);
    expect(ended, isFalse);
    call.add(null);
    await pumpEventQueue();
    expect(ended, isTrue);
    expect(call.hasListener, isFalse);
  });

  testWidgets('no microphone: the reason, and a button to try again', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'seen_guide': true});
    final mic = _TroubledMic()
      ..trouble = 'NotFoundError: Requested device not found';
    await tester.pumpWidget(
      LowEndApp(
        key: UniqueKey(),
        toneOutput: SilentToneOutput(),
        clickOutput: SilentClickOutput(),
        pianoOutput: SilentPianoOutput(),
        micInput: mic,
        settings: await AppSettings.load(),
      ),
    );
    await tester.pumpAndSettle();
    final scope = AudioScope.of(tester.element(find.byType(HomeShell)));
    scope.navigation.open(AppSection.tuner);
    await tester.pumpAndSettle();
    expect(scope.tuner.status, TunerStatus.failed);
    expect(find.text('Microphone unavailable'), findsOneWidget);
    await tester.tap(find.byKey(TunerPanel.micWhyKey));
    await tester.pumpAndSettle();
    expect(find.textContaining('No microphone was found'), findsOneWidget);

    mic.trouble = null;
    await tester.tap(find.byKey(TunerPanel.micRetryKey));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(scope.tuner.status, TunerStatus.listening);
    expect(find.textContaining('No microphone was found'), findsNothing);
    unawaited(scope.tuner.stop());
    await tester.pumpAndSettle();
  });
}
