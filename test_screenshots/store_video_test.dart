// Films the store video: the real app, driven as a player would use it,
// frame by frame at 30 a second, with what the app asked its outputs to play
// written down so that the sound can be put back under the picture.
//
//   VIDEO_OUT=/tmp/video/out flutter test test_screenshots/store_video_test.dart --tags ui_review
//
// Needs ffmpeg, and in VIDEO_OUT: tuner16k.f32 (the bass string the tuner
// hears) and peaks.u16 (the Player track's wave), made beforehand.
@Tags(['ui_review'])
// The silent outputs are test doubles, as in the other screenshot files.
// ignore_for_file: invalid_use_of_visible_for_testing_member
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/home_shell.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/audio/audio_scope.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/loop_transport.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/track_files.dart';
import 'package:low_end/audio/track_output.dart';
import 'package:low_end/features/harmony/chord_row.dart';
import 'package:low_end/features/metronome/time_signature.dart';
import 'package:low_end/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../test/material_ui_finders.dart';

final _out = Platform.environment['VIDEO_OUT'] ?? '/tmp/video/out';
final _preview = Platform.environment['VIDEO_PREVIEW'] == '1';
final _lang = Platform.environment['VIDEO_LANG'] ?? 'en';

Future<ByteData> _file(String path) async =>
    ByteData.sublistView(await File(path).readAsBytes());

final _log = <Map<String, Object?>>[];
DateTime? _zero;
double get _now =>
    _zero == null ? -1 : clock.now().difference(_zero!).inMicroseconds / 1e6;

/// The piano as the app asks for it, on a grid of bar lines as a real loop.
class _Piano extends SilentPianoOutput {
  double? gridStart;
  double barSeconds = 2;
  Map<String, Object?>? firstLoop;
  TimeSignature? firstSignature;

  double nextLine(double lead) {
    final now = _now;
    final k = ((now + lead - gridStart!) / barSeconds).ceil();
    return gridStart! + k * barSeconds;
  }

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
  }) async {
    final wasPlaying = this.chords != null;
    final started = await super.play(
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
    barSeconds = 60 / bpm * signature.beats;
    final delay = started.delay.inMicroseconds / 1e6;
    if (!wasPlaying) gridStart = _now + delay;
    final loop = {
      'chords': chords,
      'second': [for (final c in secondHalves) c],
      'style': style.name,
      'bpm': bpm,
      'numerator': signature.numerator,
      'denominator': signature.denominator,
      'a4': a4,
      'phase': phase,
    };
    firstSignature ??= signature;
    firstLoop ??= loop;
    _log.add({
      'e': 'piano',
      't': _now,
      'delay': delay,
      'handOver': handOver,
      ...loop,
    });
    return started;
  }

  @override
  Duration? beginHandOver({required Duration lead, bool letDown = true}) {
    if (chords == null) return null;
    super.beginHandOver(lead: lead, letDown: letDown);
    final wait = nextLine(lead.inMicroseconds / 1e6) - _now;
    _log.add({'e': 'handOver', 't': _now, 'wait': wait});
    return handOverIn = Duration(microseconds: (wait * 1e6).round());
  }

  @override
  Future<void> stop() async {
    if (chords != null) _log.add({'e': 'pianoStop', 't': _now});
    await super.stop();
  }
}

/// The click, coming in on the piano's next bar line when it plays.
class _Click extends SilentClickOutput {
  _Click(this.piano);
  final _Piano piano;
  var bars = 0;
  final wavs = <String, Uint8List>{};

  @override
  Future<LoopStart> play(
    Uint8List barWav, {
    bool fromTheTop = false,
    bool atMeeting = false,
  }) async {
    final wait = piano.chords != null && piano.gridStart != null
        ? piano.nextLine(0.06) - _now
        : 0.0;
    delay = Duration(microseconds: (wait * 1e6).round());
    final started = await super.play(
      barWav,
      fromTheTop: fromTheTop,
      atMeeting: atMeeting,
    );
    final name = 'click_${bars++}.wav';
    wavs[name] = barWav;
    _log.add({'e': 'click', 't': _now, 'delay': wait, 'wav': name});
    return started;
  }

  @override
  Future<void> stop() async {
    if (bar != null) _log.add({'e': 'clickStop', 't': _now});
    await super.stop();
  }
}

class _Touch {
  _Touch(this.down, this.at);
  final double down;
  Offset at;
  double? up;
}

/// A soft circle where the finger touches, as screen recordings show it.
class _TouchPainter extends CustomPainter {
  _TouchPainter(this.touches, this.time, Listenable repaint)
    : super(repaint: repaint);
  final List<_Touch> touches;
  final double Function() time;

  @override
  void paint(Canvas canvas, Size size) {
    final now = time();
    for (final t in touches) {
      if (now < t.down) continue;
      final up = t.up;
      final sinceDown = now - t.down;
      final grow = math.min(1.0, sinceDown / 0.12);
      double alpha;
      double radius;
      if (up == null || now <= up) {
        alpha = 1;
        radius = 20 + 4 * grow;
      } else {
        final k = (now - up) / 0.35;
        if (k >= 1) continue;
        alpha = 1 - k;
        radius = 24 + 18 * k;
      }
      canvas.drawCircle(
        t.at,
        radius,
        Paint()
          ..color = const Color(0xFFF3E9D2).withValues(alpha: 0.30 * alpha),
      );
      canvas.drawCircle(
        t.at,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = const Color(0xFFF3E9D2).withValues(alpha: 0.85 * alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_TouchPainter old) => true;
}

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(await File(key).readAsBytes());
}

Future<Float32List> _decode(Uint8List flac, int frames) async {
  final dir = await Directory.systemTemp.createTemp('flac');
  final f = File('${dir.path}/a.flac');
  await f.writeAsBytes(flac);
  final r = await Process.run('ffmpeg', [
    '-v', 'quiet', '-i', f.path, '-f', 'f32le', '-ac', '1', '-ar', '48000', //
    '-',
  ], stdoutEncoding: null);
  final bytes = Uint8List.fromList(r.stdout as List<int>);
  final all = bytes.buffer.asFloat32List(0, bytes.length ~/ 4);
  final out = Float32List(frames);
  out.setRange(0, math.min(frames, all.length), all);
  await dir.delete(recursive: true);
  return out;
}

void main() {
  setUpAll(() async {
    Future<void> load(String family, List<String> files) async {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(_file(f));
      }
      await loader.load();
    }

    await load('Edwin', [
      'assets/fonts/Edwin-Roman.otf',
      'assets/fonts/Edwin-Bold.otf',
    ]);
    await load('NotoMusic', ['assets/fonts/NotoMusic-Regular.ttf']);
    await load('MaterialIcons', ['test/fonts/materialicons-regular.otf']);
  });

  testWidgets('store video', (tester) async {
    final l10n = lookupAppLocalizations(Locale(_lang));
    WidgetsApp.debugAllowBannerOverride = false;
    addTearDown(() => WidgetsApp.debugAllowBannerOverride = true);
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 2.625;
    tester.platformDispatcher.localesTestValue = [Locale(_lang)];
    tester.platformDispatcher.localeTestValue = Locale(_lang);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final piano = _Piano();
    final click = _Click(piano);
    final mic = FakeMicInput();
    final track = SilentTrackOutput(length: const Duration(seconds: 64));
    final files = FakeTrackFiles(
      next: TrackRef(uri: 'content://rehearsal', name: 'Band rehearsal.m4a'),
    );
    final touches = <_Touch>[];
    final tick = ValueNotifier(0);
    var frame = 0;
    double videoTime() => frame / 30;
    const rootKey = Key('videoRoot');

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: rootKey,
          child: Stack(
            fit: StackFit.expand,
            children: [
              LowEndApp(
                toneOutput: SilentToneOutput(),
                clickOutput: click,
                pianoOutput: piano,
                micInput: mic,
                trackOutput: track,
                trackFiles: files,
              ),
              IgnorePointer(
                child: CustomPaint(
                  painter: _TouchPainter(touches, videoTime, tick),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // The sound the tuner hears, and the Player track's wave.
    final tunerBytes = (await tester.runAsync(
      () => File('$_out/tuner16k.f32').readAsBytes(),
    ))!;
    final tunerSound = tunerBytes.buffer.asFloat32List();
    var tunerFrom = -1;
    final peaks = (await tester.runAsync(
      () => File('$_out/peaks.u16').readAsBytes(),
    ))!.buffer.asUint16List();

    final playerLog = <List<double>>[];
    _zero = clock.now();

    Future<void> capture() async {
      if (_preview && frame % 15 != 0) return;
      await tester.runAsync(() async {
        final element = find.byKey(rootKey).evaluate().single;
        final ui.Image image =
            await (element.renderObject! as RenderRepaintBoundary).toImage(
              pixelRatio: 2.625,
            );
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final dir = _preview ? 'preview' : 'frames';
        await File('$_out/$dir/${frame.toString().padLeft(4, '0')}.png')
            .writeAsBytes(png!.buffer.asUint8List());
      });
    }

    const step = Duration(microseconds: 33333);
    Future<void> oneFrame() async {
      // What the tuner hears in this frame.
      if (tunerFrom >= 0 && mic.isCapturing) {
        const n = 16000 ~/ 30;
        final end = math.min(tunerSound.length, tunerFrom + n);
        if (tunerFrom < end) {
          mic.add(
            Float64List.fromList([
              for (var i = tunerFrom; i < end; i++) tunerSound[i].toDouble(),
            ]),
          );
        }
        tunerFrom += n;
      }
      track.advance(step);
      frame++;
      tick.value = frame;
      final target = _zero!.add(Duration(microseconds: frame * 33333));
      final lag = target.difference(clock.now());
      await tester.pump(lag > Duration.zero ? lag : Duration.zero);
      playerLog.add([
        _now,
        track.playing ? 1 : 0,
        track.position.inMicroseconds / 1e6,
        track.speed,
      ]);
      await capture();
    }

    Future<void> hold(double seconds) async {
      final until = videoTime() + seconds;
      while (videoTime() < until - 1e-6) {
        await oneFrame();
      }
    }

    Future<void> tapAt(Offset at, {double press = 0.1}) async {
      final touch = _Touch(videoTime(), at);
      touches.add(touch);
      _log.add({'e': 'tap', 't': _now, 'x': at.dx, 'y': at.dy});
      final g = await tester.startGesture(at);
      await hold(press);
      await g.up();
      touch.up = videoTime();
      await oneFrame();
    }

    Future<void> drag(Offset from, Offset to, double seconds) async {
      final touch = _Touch(videoTime(), from);
      touches.add(touch);
      final g = await tester.startGesture(from);
      await oneFrame();
      final n = (seconds * 30).round();
      for (var i = 1; i <= n; i++) {
        final k = Curves.easeInOut.transform(i / n);
        final p = Offset.lerp(from, to, k)!;
        await g.moveTo(p);
        touch.at = p;
        await oneFrame();
      }
      await g.up();
      touch.up = videoTime();
      await oneFrame();
    }

    Finder tab(String tooltip) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.tooltip(tooltip),
    );

    final harmony = AudioScope.of(tester.element(find.byType(HomeShell)))
        .harmony;
    final metronome = AudioScope.of(tester.element(find.byType(HomeShell)))
        .metronome;
    var lastStep = '';
    void onHarmony() {
      final s =
          '${harmony.isPlaying}/${harmony.isStarting}/${harmony.step}/${harmony.half}';
      if (s == lastStep) return;
      lastStep = s;
      _log.add({
        'e': 'step',
        't': _now,
        'playing': harmony.isPlaying,
        'starting': harmony.isStarting,
        'step': harmony.step,
        'half': harmony.half,
      });
    }

    harmony.addListener(onHarmony);
    var lastBeat = '';
    void onMetronome() {
      final s = '${metronome.isPlaying}/${metronome.beat}';
      if (s == lastBeat) return;
      lastBeat = s;
      _log.add({
        'e': 'beat',
        't': _now,
        'beat': metronome.beat,
        'left': metronome.beatsLeft,
      });
    }

    metronome.addListener(onMetronome);
    void mark(String scene) =>
        _log.add({'e': 'scene', 't': _now, 'name': scene});

    // ---- Harmony: choose Billie's Bounce, start it, jump to a bar.
    mark('harmony');
    final hub = tester.getCenter(find.text(l10n.harmonyHint));
    await hold(1.0);
    await tapAt(tester.getCenter(find.byKey(const Key('songsButton'))));
    await hold(0.6);
    final billie = find.text("Billie's Bounce");
    for (var i = 0; i < 4; i++) {
      final visible =
          billie.evaluate().isNotEmpty && tester.getCenter(billie).dy < 600;
      if (visible) break;
      await drag(const Offset(205, 640), const Offset(205, 250), 0.45);
      await hold(0.25);
    }
    await hold(0.3);
    await tapAt(tester.getCenter(billie));
    await hold(0.8);
    await tapAt(hub);
    await hold(3.2);
    await tapAt(tester.getCenter(find.byKey(ChordSheet.arrowKey)));
    await hold(1.0);
    // A bar further on in the open sheet: the music goes there on the
    // next bar line.
    final sheet = find.byKey(ChordSheet.sheetKey);
    final cells = find.descendant(
      of: sheet,
      matching: find.byType(GestureDetector),
    );
    stdout.writeln('sheet cells: ${cells.evaluate().length}');
    final target = find.descendant(
      of: sheet,
      matching: find.textContaining(Platform.environment['VIDEO_BAR'] ?? 'B°'),
    );
    stdout.writeln(
      'targets: ${target.evaluate().length} ${[for (final e in target.evaluate()) tester.getCenter(find.byWidget(e.widget))]}',
    );
    await tapAt(tester.getCenter(target.first));
    await hold(2.6);

    // ---- Metronome: the click comes in on the Harmony's bar line.
    mark('metronome');
    await tapAt(tester.getCenter(tab(l10n.metronomeTab)));
    await hold(0.7);
    await tapAt(tester.getCenter(find.text(l10n.metronomeHint)));
    await hold(4.8);

    // ---- Tuner: touching it pauses the music; a string comes up to pitch.
    mark('tuner');
    await tapAt(tester.getCenter(tab(l10n.tunerTab)));
    await hold(0.5);
    await tapAt(tester.getCenter(find.byKey(const Key('tunerHub'))));
    await hold(0.3);
    _log.add({'e': 'tunerSound', 't': _now});
    tunerFrom = 0;
    await hold(2.1);

    // ---- Player: a passage looped, slowed down.
    mark('player');
    final player = AudioScope.of(tester.element(find.byType(HomeShell))).player;
    await player.open(files.next!);
    files.peakStreams.last.add(peaks);
    await files.peakStreams.last.close();
    await player.setLoop(
      const Duration(seconds: 33),
      const Duration(seconds: 36),
    );
    await player.seek(const Duration(seconds: 33));
    await tapAt(tester.getCenter(tab(l10n.playerTab)));
    await hold(0.6);
    await tapAt(tester.getCenter(find.byKey(const Key('playerSpeed'))));
    await hold(0.5);
    await tapAt(tester.getCenter(find.textContaining('80').last));
    await hold(0.5);
    await tapAt(tester.getCenter(find.byKey(const Key('playerHub'))));
    await hold(4.6);
    mark('end');

    harmony.removeListener(onHarmony);
    metronome.removeListener(onMetronome);
    await tester.runAsync(() async {
      for (final e in click.wavs.entries) {
        await File('$_out/${e.key}').writeAsBytes(e.value);
      }
      // The Harmony loop as the app asked for it, from its first bar.
      final loop = piano.firstLoop!;
      final chords = [
        for (final c in loop['chords']! as List) [...(c as List).cast<int>()],
      ];
      final second = [
        for (final c in loop['second']! as List)
          c == null ? null : [...(c as List).cast<int>()],
      ];
      final style = PianoStyle.values.byName(loop['style']! as String);
      final lib = PianoLibrary(_decode, bundle: _DiskBundle());
      final samples = await lib.forChords([
        ...chords,
        for (final c in second) ?c,
      ], bass: style == PianoStyle.walking);
      final wav = PianoSound.loopWav(
        samples: samples,
        chords: chords,
        style: style,
        bpm: loop['bpm']! as int,
        signature: piano.firstSignature!,
        a4: loop['a4']! as double,
        secondHalves: second,
      ).wav;
      await File('$_out/harmony_loop.wav').writeAsBytes(wav);
      await File('$_out/log.json').writeAsString(
        jsonEncode({'events': _log, 'player': playerLog, 'frames': frame}),
      );
    });
  }, timeout: const Timeout(Duration(minutes: 30)));
}
