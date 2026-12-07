// The tuning fork's violin on the fake engine: it loops after the first bow
// stroke, plays faster or slower for another reference, glides while it
// sounds, and a stop while the recording is read leaves nothing sounding.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/loop_transport.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/violin_tone_output.dart';

import 'fake_loop_engine.dart';

void main() {
  late FakeLoopEngine engine;
  late Completer<void> read;
  late int reads;
  late ViolinToneOutput violin;

  setUp(() {
    engine = FakeLoopEngine();
    read = Completer<void>();
    reads = 0;
    violin = ViolinToneOutput(
      engine: engine,
      engineReady: () async {},
      recording: () async {
        reads++;
        await read.future;
        return fakeWav(const Duration(seconds: 10));
      },
    );
  });

  Iterable<FakeVoice> sounding() => engine.playing('violin-a4.wav');

  test('the A loops from after the first bow stroke', () async {
    read.complete();
    await violin.play([440], [1], 0.8);
    final voice = sounding().single;
    expect(voice.looping, isTrue);
    expect(voice.loopingStartAt, ViolinToneOutput.loopStart);
    expect(voice.speed, 1);
  });

  test('another reference: the same recording, faster or slower', () async {
    read.complete();
    await violin.play([415], [1], 0.8);
    expect(sounding().single.speed, closeTo(415 / 440, 1e-12));
  });

  test('a new reference while it sounds glides, with no new note', () async {
    read.complete();
    await violin.play([440], [1], 0.8);
    final voice = sounding().single;
    await violin.play([442], [1], 0.8);
    expect(sounding().single, same(voice));
    expect(voice.speed, closeTo(442 / 440, 1e-12));
  });

  test('a stop lets it go; the recording is read only once', () async {
    read.complete();
    await violin.play([440], [1], 0.8);
    await violin.stop();
    engine.advance(const Duration(milliseconds: 100));
    expect(sounding(), isEmpty);
    await violin.play([440], [1], 0.8);
    expect(sounding(), hasLength(1));
    expect(reads, 1);
    expect(engine.loaded, ['violin-a4.wav']);
  });

  test('a stop while the recording is read: nothing sounds after', () async {
    final playing = violin.play([440], [1], 0.8);
    await Future<void>.delayed(Duration.zero);
    await violin.stop();
    read.complete();
    await expectLater(playing, throwsA(isA<LoopNotWanted>()));
    expect(sounding(), isEmpty, reason: 'a violin started after the stop');
  });

  test('the recording: two channels as long, longer than the loop start', () {
    final frames = [
      for (final asset in [
        ViolinToneOutput.leftAsset,
        ViolinToneOutput.rightAsset,
      ])
        PianoLibrary.flacFrames(File(asset).readAsBytesSync()),
    ];
    expect(frames[0], frames[1]);
    // At 48 kHz, several seconds of loop after the start.
    expect(frames[0] / 48000, greaterThan(5));
  });
}
