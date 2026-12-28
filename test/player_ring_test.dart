// The ring of the Player is the clock of the track (RF-PLY-03).

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/features/player/clock_text.dart';
import 'package:low_end/features/player/player_dial.dart';
import 'package:low_end/features/player/ring_wave.dart';
import 'package:low_end/features/player/ring_window.dart';
import 'package:low_end/features/player/time_scale.dart';
import 'package:low_end/features/player/track_peaks.dart';
import 'package:low_end/widgets/dial.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  timeScaleTests();
  group('the ticks', () {
    RingWindow whole(Duration d) => RingWindow.whole(d);

    test('every minute for a usual track', () {
      const six = Duration(minutes: 6, seconds: 3);
      expect(tickInterval(six), const Duration(minutes: 1));
      expect(tickTimes(whole(six)), [
        for (var m = 1; m <= 6; m++) Duration(minutes: m),
      ]);
    });

    test('every ten seconds under two minutes', () {
      const short = Duration(seconds: 65);
      expect(tickInterval(short), const Duration(seconds: 10));
      expect(tickTimes(whole(short)).length, 6);
      expect(
        tickInterval(const Duration(minutes: 2)),
        const Duration(minutes: 1),
      );
    });

    test('every five minutes over twenty', () {
      const long = Duration(minutes: 52);
      expect(tickInterval(long), const Duration(minutes: 5));
      expect(tickTimes(whole(long)).length, 10);
      expect(
        tickInterval(const Duration(minutes: 20)),
        const Duration(minutes: 1),
      );
    });

    test('closer together in a short window', () {
      expect(
        tickInterval(const Duration(seconds: 4)),
        const Duration(milliseconds: 500),
      );
      expect(
        tickInterval(const Duration(seconds: 5)),
        const Duration(seconds: 1),
      );
      expect(
        tickInterval(const Duration(seconds: 19)),
        const Duration(seconds: 1),
      );
      expect(
        tickInterval(const Duration(seconds: 20)),
        const Duration(seconds: 5),
      );
      expect(
        tickInterval(const Duration(seconds: 59)),
        const Duration(seconds: 5),
      );
      expect(
        tickInterval(const Duration(seconds: 60)),
        const Duration(seconds: 10),
      );
    });

    test('no tick at the start, nor at the very end', () {
      expect(tickTimes(whole(const Duration(minutes: 3))), [
        const Duration(minutes: 1),
        const Duration(minutes: 2),
      ]);
      expect(tickTimes(whole(const Duration(seconds: 5))), [
        for (var s = 1; s < 5; s++) Duration(seconds: s),
      ]);
      expect(tickTimes(whole(Duration.zero)), isEmpty);
    });

    test('in a window they fall on the true multiples of the track', () {
      // 1:07 to 1:15 is 8 s: a tick every second, at 1:08, 1:09…
      const window = RingWindow(Duration(seconds: 67), Duration(seconds: 75));
      expect(tickTimes(window), [
        for (var s = 68; s < 75; s++) Duration(seconds: s),
      ]);
      // A window that starts on a tick leaves that one to the seam.
      const aligned = RingWindow(Duration(seconds: 60), Duration(seconds: 70));
      expect(tickTimes(aligned).first, const Duration(seconds: 61));
    });
  });

  group('the window of the ring', () {
    const track = Duration(minutes: 6);

    test('the whole track maps to a turn, from 12 o\'clock', () {
      final window = RingWindow.whole(track);
      expect(window.length, track);
      expect(window.angleOf(Duration.zero), 0);
      expect(
        window.angleOf(const Duration(minutes: 3)),
        closeTo(math.pi, 1e-9),
      );
      expect(window.angleOf(track), closeTo(2 * math.pi, 1e-9));
      // Outside it stops at the edges.
      expect(
        window.angleOf(const Duration(minutes: 9)),
        closeTo(2 * math.pi, 1e-9),
      );
      expect(window.angleOf(const Duration(seconds: -4)), 0);
    });

    test('time and angle are the two ways of one map', () {
      final window = RingWindow.whole(track);
      for (final seconds in [0, 1, 90, 211, 359]) {
        final t = Duration(seconds: seconds);
        expect(window.timeAt(window.angleOf(t)), t);
      }
    });

    test('a window that starts later counts from its start', () {
      const window = RingWindow(Duration(seconds: 10), Duration(seconds: 20));
      expect(
        window.angleOf(const Duration(seconds: 15)),
        closeTo(math.pi, 1e-9),
      );
      expect(window.timeAt(math.pi / 2), const Duration(milliseconds: 12500));
      expect(
        window,
        const RingWindow(Duration(seconds: 10), Duration(seconds: 20)),
      );
    });

    test('fractionOf and timeAtFraction are the two ways of one map, and '
        'stop at the edges', () {
      final w = RingWindow(
        const Duration(seconds: 45),
        const Duration(seconds: 135),
      );
      expect(w.fractionOf(const Duration(seconds: 45)), 0);
      expect(w.fractionOf(const Duration(seconds: 90)), 0.5);
      expect(w.fractionOf(const Duration(seconds: 200)), 1);
      expect(w.fractionOf(Duration.zero), 0);
      expect(w.timeAtFraction(0.5), const Duration(seconds: 90));
      expect(w.timeAtFraction(-1), const Duration(seconds: 45));
      expect(w.timeAtFraction(2), const Duration(seconds: 135));
      expect(w.angleOf(const Duration(seconds: 90)), closeTo(math.pi, 1e-9));
      expect(RingWindow.whole(Duration.zero).fractionOf(Duration.zero), 0);
    });

    test('an empty window is at the top', () {
      expect(
        RingWindow.whole(Duration.zero).angleOf(const Duration(seconds: 1)),
        0,
      );
    });

    test('a touch at 3 o\'clock is a quarter of the window', () {
      const size = Size(300, 300);
      final whole = RingWindow.whole(track);
      // Right of the centre: a quarter turn.
      final angle = touchAngle(const Offset(280, 150), size);
      expect(angle, closeTo(math.pi / 2, 1e-9));
      expect(whole.timeAt(angle), const Duration(seconds: 90));
      // Above: the start. Left: three quarters. Below: half.
      expect(touchAngle(const Offset(150, 10), size), closeTo(0, 1e-9));
      expect(
        touchAngle(const Offset(20, 150), size),
        closeTo(3 * math.pi / 2, 1e-9),
      );
      expect(touchAngle(const Offset(150, 290), size), closeTo(math.pi, 1e-9));
    });

    group('the passage', () {
      test('has a quarter of its length as margin on each side', () {
        // 20 s: a margin of 5 s.
        final window = RingWindow.passage(
          const Duration(seconds: 60),
          const Duration(seconds: 80),
          track,
        );
        expect(
          window,
          const RingWindow(Duration(seconds: 55), Duration(seconds: 85)),
        );
      });

      test('the margin is at least half a second and at most ten', () {
        final short = RingWindow.passage(
          const Duration(seconds: 60),
          const Duration(seconds: 61),
          track,
        );
        expect(short.from, const Duration(milliseconds: 59500));
        expect(short.to, const Duration(milliseconds: 61500));
        final long = RingWindow.passage(
          const Duration(seconds: 30),
          const Duration(seconds: 150),
          track,
        );
        expect(long.from, const Duration(seconds: 20));
        expect(long.to, const Duration(seconds: 160));
      });

      test('never goes beyond the track', () {
        final early = RingWindow.passage(
          const Duration(seconds: 2),
          const Duration(seconds: 12),
          track,
        );
        expect(early.from, Duration.zero);
        final late = RingWindow.passage(
          const Duration(seconds: 350),
          const Duration(seconds: 359),
          track,
        );
        expect(late.to, track);
      });

      test('comes out the same with the ends the wrong way round', () {
        expect(
          RingWindow.passage(
            const Duration(seconds: 80),
            const Duration(seconds: 60),
            track,
          ),
          RingWindow.passage(
            const Duration(seconds: 60),
            const Duration(seconds: 80),
            track,
          ),
        );
      });
    });

    test('lerp goes from one window to the other', () {
      final whole = RingWindow.whole(track);
      final passage = RingWindow.passage(
        const Duration(seconds: 60),
        const Duration(seconds: 80),
        track,
      );
      expect(whole.lerp(passage, 0), whole);
      expect(whole.lerp(passage, 1), passage);
      final half = whole.lerp(passage, 0.5);
      expect(half.from, const Duration(seconds: 27, milliseconds: 500));
      expect(half.to, const Duration(seconds: 222, milliseconds: 500));
    });
  });

  group('the wave', () {
    final dial = DialGeometry(const Size(300, 300));

    test('the wave stays inside the ring, stands on its inner edge, and '
        'grows with the height', () {
      final (quietIn, quietOut) = RingWave.radii(dial, 0);
      final (loudIn, loudOut) = RingWave.radii(dial, 1);
      expect(loudIn, closeTo(dial.ringInner, 0.01));
      expect(loudOut, closeTo(dial.ringOuter, 0.01));
      // The middle of the dial stays as big as on the other tabs: the wave
      // starts on the ring's inner edge.
      expect(quietIn, closeTo(dial.ringInner, 0.01));
      expect(quietOut, greaterThan(quietIn));
      expect(quietOut, lessThan(loudOut));
      // Out of range heights stay inside the ring.
      expect(RingWave.radii(dial, 3).$2, closeTo(dial.ringOuter, 0.01));
    });

    test('the wave is one shape from the top to what is read, between the '
        "ring's edges", () {
      final heights = Float32List(RingWave.count)
        ..fillRange(0, RingWave.count, double.nan);
      for (var i = 0; i < RingWave.count ~/ 4; i++) {
        heights[i] = 1;
      }
      final read = RingWave.readCount(heights);
      expect(read, RingWave.count ~/ 4);
      final quarter = RingWave.wavePath(dial, heights, read).getBounds();
      // A quarter of the turn, from 12 to 3 o'clock, loud: up to the
      // ring's outer edge, never past it.
      expect(quarter.top, closeTo(dial.center.dy - dial.ringOuter, 0.5));
      expect(quarter.right, closeTo(dial.center.dx + dial.ringOuter, 0.5));
      expect(quarter.left, closeTo(dial.center.dx, 0.5));
      expect(quarter.bottom, closeTo(dial.center.dy, 0.5));
      // All read: a whole ring with its middle empty.
      heights.fillRange(0, RingWave.count, 0.5);
      final whole = RingWave.wavePath(
        dial,
        heights,
        RingWave.readCount(heights),
      );
      expect(whole.contains(dial.center), isFalse);
      final (inner, outer) = RingWave.radii(dial, 0.5);
      final between = dial.center + Offset(0, (inner + outer) / 2);
      expect(whole.contains(between), isTrue);
      expect(whole.contains(dial.center + Offset(0, outer + 2)), isFalse);
    });

    test('the bars are worked out once for the peaks and the window, not '
        'again by each painter', () {
      final peaks = _CountingPeaks()
        ..add(
          Uint16List.fromList([
            for (var i = 0; i < 6000; i++) (i * 37) % 32000,
          ]),
        );
      RingWave painter(RingWindow window) => RingWave(
        peaks: peaks,
        window: window,
        color: const Color(0xFF888888),
      );
      final whole = RingWindow.whole(const Duration(minutes: 1));
      void paint(RingWave wave) {
        final recorder = PictureRecorder();
        wave.paint(Canvas(recorder), const Size(300, 300));
        recorder.endRecording().dispose();
      }

      paint(painter(whole));
      paint(painter(whole));
      paint(painter(RingWindow.whole(const Duration(minutes: 1))));
      expect(peaks.worked, 1);
      // Another window, or more peaks read: once more each.
      paint(painter(RingWindow.whole(const Duration(minutes: 2))));
      expect(peaks.worked, 2);
      peaks.add(Uint16List.fromList([for (var i = 0; i < 100; i++) 9000]));
      paint(painter(RingWindow.whole(const Duration(minutes: 2))));
      expect(peaks.worked, 3);
    });

    test('the playhead moves on screen once it has gone half a pixel', () {
      const length = Duration(seconds: 100);
      // 100 s on 1000 pixels: half a pixel is 50 ms.
      bool moved(int ms) => movedHalfPixel(
        Duration.zero,
        Duration(milliseconds: ms),
        length: length,
        pixels: 1000,
      );
      expect(moved(49), isFalse);
      expect(moved(50), isTrue);
      expect(moved(-50), isTrue);
      // Nothing to draw on yet: always.
      expect(
        movedHalfPixel(Duration.zero, Duration.zero, length: length, pixels: 0),
        isTrue,
      );
    });
    test('rests with no track, and with none read and no rest colour paints '
        'nothing, with no error', () {
      for (final rest in [null, const Color(0xFF444444)]) {
        final recorder = PictureRecorder();
        RingWave(
          peaks: null,
          window: RingWindow.whole(Duration.zero),
          color: const Color(0xFF888888),
          rest: rest,
          restEdge: const Color(0xFF999999),
        ).paint(Canvas(recorder), const Size(300, 300));
        recorder.endRecording().dispose();
      }
    });

    test('paints, whole or partly read, with or without a passage', () {
      final peaks = TrackPeaks();
      for (final passage in [
        null,
        (const Duration(seconds: 10), const Duration(seconds: 20)),
      ]) {
        final recorder = PictureRecorder();
        final canvas = Canvas(recorder);
        final painter = RingWave(
          peaks: peaks,
          window: RingWindow.whole(const Duration(minutes: 1)),
          color: const Color(0xFF888888),
          passage: passage,
          passageColor: const Color(0xFFCD7F32),
          rest: const Color(0xFF444444),
          restEdge: const Color(0xFF999999),
        );
        // Nothing read: resting bars, and no error.
        painter.paint(canvas, const Size(300, 300));
        peaks.add(
          Uint16List.fromList([
            for (var i = 0; i < 1500; i++) (i * 37) % 32000,
          ]),
        );
        painter.paint(canvas, const Size(300, 300));
        peaks.add(
          Uint16List.fromList([
            for (var i = 0; i < 4500; i++) (i * 91) % 32000,
          ]),
        );
        peaks.finish();
        painter.paint(canvas, const Size(300, 300));
        recorder.endRecording().dispose();
      }
    });
  });
}

void timeScaleTests() {
  group('the times round the ring (RF-PLY-03)', () {
    List<String> labels(Duration length) => [
      for (final t in TimeScale.of(length).labels(length)) clockText(t),
    ];

    test('a number every round step, never more than eight', () {
      expect(labels(const Duration(minutes: 6, seconds: 3)), [
        '0:00',
        '1:00',
        '2:00',
        '3:00',
        '4:00',
        '5:00',
      ]);
      expect(labels(const Duration(seconds: 27)), [
        '0:00',
        '0:05',
        '0:10',
        '0:15',
        '0:20',
        '0:25',
      ]);
      expect(
        TimeScale.of(const Duration(minutes: 12)).major,
        const Duration(minutes: 2),
      );
      expect(
        TimeScale.of(const Duration(seconds: 3)).major,
        const Duration(seconds: 1),
      );
      expect(
        TimeScale.of(const Duration(hours: 6)).major,
        const Duration(hours: 1),
      );
      for (var s = 1; s < 4 * 3600; s += 7) {
        final length = Duration(seconds: s);
        expect(
          TimeScale.of(length).labels(length).length,
          lessThanOrEqualTo(TimeScale.maxLabels),
          reason: '$length',
        );
      }
    });

    test('no number crowds the 0:00 at the end of the turn', () {
      // 6:00 is 99% of the way round: left out.
      expect(labels(const Duration(minutes: 6, seconds: 3)).last, '5:00');
    });

    test('short ticks fall between the numbers', () {
      const length = Duration(minutes: 6, seconds: 3);
      final scale = TimeScale.of(length);
      final ticks = scale.ticks(length);
      expect(ticks.first, const Duration(seconds: 15));
      expect(ticks.every((t) => t.inSeconds % 60 != 0 && t < length), isTrue);
    });

    test('a time sits outside its tick on every side of the dial', () {
      const centre = Offset(100, 100), size = Size(30, 14);
      for (var a = 0.0; a < 2 * math.pi; a += 0.1) {
        final at = labelCentre(centre, 80, a, size);
        final box = Rect.fromCenter(
          center: at,
          width: size.width,
          height: size.height,
        );
        final tick = centre + Offset(math.sin(a), -math.cos(a)) * 80;
        expect(box.inflate(-0.5).contains(tick), isFalse, reason: '$a');
      }
    });

    test('the Player keeps a band outside the ring on the same dial', () {
      final player = PlayerDialGeometry(const Size(328, 328));
      final other = DialGeometry(const Size(328, 328));
      expect(player.radius, other.radius);
      expect(player.labelled, isTrue);
      expect(player.ringOuter, lessThan(other.ringOuter - 20));
      expect(player.hub, lessThan(player.ringInner));
      expect(PlayerDialGeometry(const Size(200, 200)).labelled, isFalse);
      // With no track there are no times: the ring is as big as the others.
      expect(
        PlayerDialGeometry(const Size(328, 328), timed: false).ringOuter,
        other.ringOuter,
      );
    });
  });
}

/// Peaks that count how many times the ring's bars are worked out of them.
class _CountingPeaks extends TrackPeaks {
  var worked = 0;

  @override
  Float32List heights(Duration from, Duration to, int count) {
    worked++;
    return super.heights(from, to, count);
  }
}
