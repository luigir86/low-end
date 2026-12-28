import 'dart:async';

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/pitch.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/tuner/tuner_controller.dart';
import 'package:low_end/features/tuner/tuner_reading.dart';
import 'package:record/record.dart';

import 'material_ui_finders.dart';

/// Chunk number [chunk] of a continuous sine, as the microphone would send it.
Float64List _sine(double hz, int length, {int chunk = 0, int rate = 16000}) =>
    Float64List.fromList([
      for (var i = chunk * length; i < (chunk + 1) * length; i++)
        0.3 * math.sin(2 * math.pi * hz * i / rate),
    ]);

void main() {
  group('Note.nearest and cents', () {
    test('finds the nearest note and how far off it is', () {
      expect(Note.nearest(41.2), const Note(4, 1));
      expect(Note.nearest(30.87), const Note(11, 0));
      expect(Note.nearest(442, a4: 442), const Note(9, 4));
      expect(const Note(9, 4).centsOf(440), closeTo(0, 1e-9));
      expect(const Note(9, 4).centsOf(442.55), closeTo(10, 0.1));
      expect(const Note(9, 4).centsOf(437.47), closeTo(-10, 0.1));
    });
  });

  group('TunerReading', () {
    test('names the nearest note, even when far off', () {
      final r = TunerReading.of(43.65);
      expect(r.target, const Note(5, 1));
      expect(r.played, const Note(5, 1));
      expect(r.inTune, isTrue);
    });

    test('measures the distance in cents', () {
      final r = TunerReading.of(44.5);
      expect(r.target, const Note(5, 1));
      expect(r.cents, closeTo(33, 2));
      expect(r.inTune, isFalse);
    });

    test('follows the reference pitch', () {
      final r = TunerReading.of(55.25, a4: 442);
      expect(r.target, const Note(9, 1));
      expect(r.inTune, isTrue);
    });

    test('the verdict goes by the cents as they are written', () {
      TunerReading off(double cents) =>
          TunerReading.of(440 * math.pow(2, cents / 1200).toDouble());
      expect(off(5.4).wholeCents, 5);
      expect(off(5.4).inTune, isTrue);
      expect(off(-5.4).inTune, isTrue);
      expect(off(5.6).inTune, isFalse);
    });
  });

  group('TunerController', () {
    test('reads a note from the microphone and stops cleanly', () async {
      final mic = FakeMicInput();
      final tuner = TunerController(mic);
      await tuner.start();
      expect(tuner.status, TunerStatus.listening);

      // Half a second of A1 in 100 ms chunks.
      for (var i = 0; i < 5; i++) {
        mic.add(_sine(55, 1600, chunk: i));
        await Future<void>.delayed(Duration.zero);
      }
      expect(tuner.frequency, closeTo(55, 0.2));

      await tuner.stop();
      expect(tuner.status, TunerStatus.idle);
      expect(tuner.frequency, isNull);
      expect(mic.isCapturing, isFalse);
    });

    test('gives twenty readings a second, whatever the pieces', () async {
      final mic = FakeMicInput();
      final tuner = TunerController(mic);
      await tuner.start();
      var readings = 0;
      tuner.addListener(() => readings++);
      // Three seconds in pieces of 30 ms, the pitch always a little higher:
      // every reading is told.
      var turns = 0.0;
      for (var i = 0; i < 100; i++) {
        final piece = Float64List(480);
        for (var s = 0; s < 480; s++) {
          turns += (110 + (i * 480 + s) / 2000) / 16000;
          piece[s] = 0.3 * math.sin(2 * math.pi * turns);
        }
        mic.add(piece);
        await Future<void>.delayed(Duration.zero);
      }
      // Fifteen, when what was over at a reading was thrown away.
      expect(readings, greaterThan(52));
      await tuner.stop();
      tuner.dispose();
    });

    test('a new string does not light the old note again', () async {
      final mic = FakeMicInput();
      final tuner = TunerController(mic);
      await tuner.start();
      for (var i = 0; i < 10; i++) {
        mic.add(_sine(55, 800, chunk: i));
        await Future<void>.delayed(Duration.zero);
      }
      for (var i = 0; i < 12; i++) {
        mic.add(Float64List(800));
        await Future<void>.delayed(Duration.zero);
      }
      expect(tuner.held, isTrue);
      final heard = <double?>[];
      tuner.addListener(() {
        if (!tuner.held) heard.add(tuner.frequency);
      });
      for (var i = 0; i < 6; i++) {
        mic.add(_sine(110, 800, chunk: i));
        await Future<void>.delayed(Duration.zero);
      }
      expect(heard, isNotEmpty);
      for (final hz in heard) {
        expect(hz, closeTo(110, 3));
      }
      await tuner.stop();
      tuner.dispose();
    });

    test('reports a refused microphone', () async {
      final tuner = TunerController(FakeMicInput(allowed: false));
      await tuner.start();
      expect(tuner.status, TunerStatus.permissionDenied);
      expect(tuner.isListening, isFalse);
    });
  });

  test('PCM bytes split across chunks decode correctly', () async {
    final bytes = Uint8List(6)
      ..buffer.asByteData().setInt16(0, 16384, Endian.little)
      ..buffer.asByteData().setInt16(2, -32768, Endian.little)
      ..buffer.asByteData().setInt16(4, 0, Endian.little);
    final chunks = Stream.fromIterable([
      Uint8List.sublistView(bytes, 0, 3),
      Uint8List.sublistView(bytes, 3, 6),
    ]);
    final samples = await chunks
        .transform(const Pcm16Decoder())
        .expand((s) => s)
        .toList();
    expect(samples, [0.5, -1.0, 0.0]);
  });

  test('listening leaves the audio of other apps alone', () {
    // With audio focus, Android stopped Spotify for good whenever the tuner
    // came on screen.
    for (final source in AndroidAudioSource.values) {
      final config = RecordMicInput.micConfig(16000, source);
      expect(config.audioInterruption, AudioInterruptionMode.none);
      expect(config.androidConfig.manageBluetooth, isFalse);
    }
  });

  testWidgets('the tuner screen shows the string being played', (tester) async {
    // A phone-sized screen, so the whole tuner fits without scrolling.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final mic = FakeMicInput();
    await tester.pumpWidget(
      LowEndApp(toneOutput: SilentToneOutput(), micInput: mic),
    );
    await tester.pumpAndSettle();
    // The app opens on the metronome, with the microphone off.
    expect(mic.isCapturing, isFalse);
    await tester.tap(find.tooltip('Tuner'));
    await tester.pumpAndSettle();
    // Opening the tuner starts listening right away.
    expect(mic.isCapturing, isTrue);
    expect(find.text('Play a note'), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      mic.add(_sine(98, 1600, chunk: i)); // G2, the top string.
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('In tune'), findsOneWidget);
    expect(find.text('G2'), findsWidgets);

    // Leaving the tuner turns the microphone off.
    await tester.tap(find.tooltip('Metronome'));
    await tester.pumpAndSettle();
    expect(mic.isCapturing, isFalse);
  });

  testWidgets('a reading redraws the dial and the scale, not the rows under '
      'them', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final mic = FakeMicInput();
    await tester.pumpWidget(
      LowEndApp(toneOutput: SilentToneOutput(), micInput: mic),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.tooltip('Tuner'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      mic.add(_sine(98, 1600, chunk: i));
      await tester.pump();
    }
    final rebuilt = <String>{};
    debugOnRebuildDirtyWidget = (element, _) =>
        rebuilt.add(element.widget.runtimeType.toString());
    for (var i = 5; i < 15; i++) {
      // A little sharp, then a little flat: the readings move.
      mic.add(_sine(98 + (i % 2) * 0.8, 1600, chunk: i));
      await tester.pump(const Duration(milliseconds: 20));
    }
    debugOnRebuildDirtyWidget = null;
    expect(rebuilt, containsAll(['_StrobeDisc', '_CentsBar']));
    expect(rebuilt, isNot(contains('ReferencePitchRow')));
    expect(rebuilt, isNot(contains('LabeledField')));
  });

  /// Opens the tuner on a narrow phone and plays [hz] until a reading shows.
  Future<void> play(
    WidgetTester tester,
    double hz, {
    String tab = 'Tuner',
    Locale locale = const Locale('en'),
  }) async {
    tester.platformDispatcher.localesTestValue = [locale];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final mic = FakeMicInput();
    await tester.pumpWidget(
      LowEndApp(toneOutput: SilentToneOutput(), micInput: mic),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.tooltip(tab));
    await tester.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      mic.add(_sine(hz, 1600, chunk: i));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 200));
  }

  double noteWidth(WidgetTester tester) {
    final note = find.text('G2').first;
    return (tester.getTopRight(note) - tester.getTopLeft(note)).dx;
  }

  testWidgets('the note keeps its size whatever the verdict says', (
    tester,
  ) async {
    await play(tester, 98);
    expect(find.text('In tune'), findsOneWidget);
    final inTune = noteWidth(tester);
    // Far enough off for the long words "Flat −36 cents".
    await tester.pumpWidget(const SizedBox());
    await play(tester, 96);
    expect(find.textContaining('Flat −'), findsOneWidget);
    expect(noteWidth(tester), closeTo(inTune, 0.01));
  });

  testWidgets('the hertz have the decimal mark of the language', (
    tester,
  ) async {
    Finder hertz(RegExp pattern) => find.byWidgetPredicate(
      (w) => w is Text && pattern.hasMatch(w.data ?? ''),
    );
    await play(tester, 98);
    expect(hertz(RegExp(r'^\d+\.\d Hz$')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await play(tester, 98, tab: 'Accordatore', locale: const Locale('it'));
    expect(hertz(RegExp(r'^\d+,\d Hz$')), findsOneWidget);
  });

  group('the microphone stops sending while the tuner listens', () {
    test('an error is noted, not thrown, and the tuner goes on', () async {
      final mic = _StreamMic();
      final tuner = TunerController(mic);
      await tuner.start();
      expect(tuner.status, TunerStatus.listening);
      mic.samples.addError(StateError('a hiccup'));
      await Future<void>.delayed(Duration.zero);
      expect(tuner.status, TunerStatus.listening);
      expect(mic.stops, 0);
    });

    test(
      'an end says the microphone failed, and a touch starts it again',
      () async {
        final mic = _StreamMic();
        final tuner = TunerController(mic);
        await tuner.start();
        await mic.samples.close();
        await Future<void>.delayed(Duration.zero);
        expect(tuner.status, TunerStatus.failed);
        expect(mic.stops, 1);
        mic.samples = StreamController<Float64List>();
        await tuner.start();
        expect(tuner.status, TunerStatus.listening);
      },
    );

    test('an end after a stop changes nothing', () async {
      final mic = _StreamMic();
      final tuner = TunerController(mic);
      await tuner.start();
      final samples = mic.samples;
      await tuner.stop();
      await samples.close();
      await Future<void>.delayed(Duration.zero);
      expect(tuner.status, TunerStatus.idle);
      expect(mic.stops, 1);
    });
  });
}

/// A microphone whose stream the test ends or breaks.
class _StreamMic implements MicInput {
  var samples = StreamController<Float64List>();
  var stops = 0;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<Stream<Float64List>> start(int sampleRate) async => samples.stream;

  @override
  Future<void> stop() async => stops++;
}
