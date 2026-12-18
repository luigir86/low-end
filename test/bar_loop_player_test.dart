import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/bar_loop_player.dart';
import 'package:low_end/audio/loop_transport.dart';

import 'fake_loop_engine.dart';

/// The looping bars on an engine with its own clock (RF-ARM-15, RF-MET-08,
/// RF-ACC-02): a loop replaced, an entry on the other loop's bar line, the
/// tail of a loop let go, the fades of a hand-over and of a new tempo.
void main() {
  const bar = Duration(seconds: 2);
  Duration ms(int n) => Duration(milliseconds: n);
  late FakeLoopEngine engine;
  late BarLoopPlayer click, piano;
  late LoopTransport transport;

  setUp(() {
    engine = FakeLoopEngine();
    transport = LoopTransport(engine: engine);
    click = BarLoopPlayer('click', transport: transport);
    piano = BarLoopPlayer(
      'piano',
      follows: true,
      crossfade: const Duration(milliseconds: 200),
      transport: transport,
    );
  });

  FakeVoice only(String name) {
    final all = engine.playing(name).toList();
    expect(all, hasLength(1), reason: name);
    return all.single;
  }

  test('a loop alone starts at once and goes round', () async {
    final start = await click.play(fakeWav(bar), bar);
    expect(start.delay, _near(Duration.zero));
    final voice = only('click-loop.wav');
    expect(voice.soundsAt(engine.now), isTrue);
    engine.advance(bar + ms(500));
    expect(voice.positionAt(engine.now), ms(500));
  });

  test('the second loop comes in on the first one\'s bar line', () async {
    await click.play(fakeWav(bar), bar);
    engine.advance(ms(1500));
    final start = await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
    expect(start.delay, _near(ms(500)));
    final voice = only('piano-loop.wav');
    expect(voice.startsAt, bar);
    expect(voice.soundsAt(engine.now), isFalse);
    engine.advance(ms(500));
    expect(voice.soundsAt(engine.now), isTrue);
  });

  test('a bar line too close to schedule is skipped', () async {
    await click.play(fakeWav(bar), bar);
    engine.advance(bar - ms(20));
    final start = await piano.play(fakeWav(bar), bar, fromTheTop: true);
    expect(start.delay, _near(bar + ms(20)));
  });

  test('a new loop from its start replaces the old on the bar line, '
      'its tail playing from there', () async {
    await click.play(fakeWav(bar), bar);
    await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
    engine.advance(bar + ms(700));
    final old = only('piano-loop.wav');
    final asked = <Duration>[];
    await piano.play(
      fakeWav(bar * 4),
      bar,
      fromTheTop: true,
      tailFor: (at) async {
        asked.add(at);
        return fakeWav(const Duration(seconds: 3));
      },
    );
    final line = bar * 2;
    // The old one stops at the very sample the new one comes in.
    expect(old.stopsAt, line);
    final fresh = engine.voices.values.where(
      (v) => v.name == 'piano-loop.wav' && v != old,
    );
    expect(fresh.single.startsAt, line);
    // Its tail starts there too, made for where the old loop is by then.
    expect(asked, [bar]);
    final tail = engine.voices.values.singleWhere((v) => v.name == 'tail.wav');
    expect(tail.startsAt, line);
    expect(tail.volumeAt(line), 1);
  });

  test('a tail made too slowly is dropped, the next bar line taken', () async {
    await click.play(fakeWav(bar), bar);
    await piano.play(fakeWav(bar), bar, fromTheTop: true);
    engine.advance(bar + ms(1800));
    final start = await piano.play(
      fakeWav(bar),
      bar,
      fromTheTop: true,
      tailFor: (_) async {
        // The bar line goes by while the tail is made.
        engine.advance(ms(300));
        return fakeWav(bar);
      },
    );
    expect(engine.voices.values.where((v) => v.name == 'tail.wav'), isEmpty);
    expect(engine.loaded.where((n) => n == 'tail.wav'), hasLength(1));
    expect(engine.disposed, hasLength(1));
    final voices = engine.voices.values
        .where((v) => v.name == 'piano-loop.wav')
        .toList();
    expect(voices.last.startsAt, bar * 3);
    expect(voices.first.stopsAt, bar * 3);
    expect(start.delay, _near(bar * 3 - engine.now));
  });

  test('a tail slow and then failing does not schedule the new loop in '
      'the past', () async {
    await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
    engine.advance(ms(300));
    piano.beginHandOver(lead: ms(500));
    await piano.play(
      fakeWav(bar * 4),
      bar,
      fromTheTop: true,
      handOver: true,
      tailFor: (_) async {
        // The bar line goes by while the tail is made, and then it fails.
        engine.advance(const Duration(seconds: 3));
        throw StateError('no tail');
      },
    );
    final fresh = engine.voices.values.last;
    expect(fresh.startsAt! >= engine.now, isTrue);
    // The old loop's next bar line: 4 s.
    expect(fresh.startsAt, bar * 2);
  });

  test('a hand-over lets the old loop down to the bar line, '
      'where the new one comes in', () async {
    await click.play(fakeWav(bar), bar);
    await piano.play(fakeWav(bar), bar, fromTheTop: true);
    engine.advance(bar + ms(400));
    final old = only('piano-loop.wav');
    final wait = piano.beginHandOver(lead: ms(500))!;
    expect(wait, ms(1600));
    final line = engine.now + wait;
    expect(old.volumeAt(line), closeTo(BarLoopPlayer.handOverLevel, 1e-9));
    // Asked again, the same bar line.
    engine.advance(ms(400));
    expect(piano.beginHandOver(lead: ms(500)), ms(1200));
    await piano.play(
      fakeWav(bar),
      bar,
      fromTheTop: true,
      handOver: true,
      tailFor: (_) async => fakeWav(bar),
    );
    expect(old.stopsAt, line);
    final tail = engine.voices.values.singleWhere((v) => v.name == 'tail.wav');
    expect(tail.startsAt, line);
    expect(tail.volumeAt(line), closeTo(BarLoopPlayer.handOverLevel, 1e-9));
  });

  test('a shorter loop replacing a longer one: the old one is let go where '
      'it is in its own length', () async {
    // A four-bar loop replaced by a one-bar loop in its third bar.
    await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
    engine.advance(bar * 2 + ms(500));
    final asked = <Duration>[];
    await piano.play(
      fakeWav(bar),
      bar,
      fromTheTop: true,
      tailFor: (at) async {
        asked.add(at);
        return fakeWav(bar);
      },
    );
    expect(asked, [bar * 2 + ms(500)]);
  });

  test('a hand-over that carries the same music on keeps the old loop at '
      'its level to the bar line', () async {
    await piano.play(fakeWav(bar), bar, fromTheTop: true);
    engine.advance(bar + ms(400));
    final old = only('piano-loop.wav');
    final wait = piano.beginHandOver(lead: ms(500), letDown: false)!;
    final line = engine.now + wait;
    expect(old.volumeAt(line), closeTo(1, 1e-9));
    await piano.play(
      fakeWav(bar),
      bar,
      fromTheTop: true,
      handOver: true,
      tailFor: (_) async => fakeWav(bar),
    );
    expect(old.stopsAt, line);
    final tail = engine.voices.values.singleWhere((v) => v.name == 'tail.wav');
    expect(tail.volumeAt(line), closeTo(1, 1e-9));
    // The next hand-over lets down again, unless asked otherwise.
    engine.advance(wait + ms(400));
    final next = piano.beginHandOver(lead: ms(500))!;
    expect(
      engine.voices.values
          .lastWhere((v) => v.name == 'piano-loop.wav')
          .volumeAt(engine.now + next),
      closeTo(BarLoopPlayer.handOverLevel, 1e-9),
    );
  });

  test('a hand-over carrying the same music on, let down after all (a new '
      'tune asked for meanwhile), goes down by the same bar line', () async {
    await piano.play(fakeWav(bar), bar, fromTheTop: true);
    engine.advance(bar + ms(400));
    final old = only('piano-loop.wav');
    final wait = piano.beginHandOver(lead: ms(500), letDown: false)!;
    final line = engine.now + wait;
    engine.advance(ms(200));
    expect(old.volumeAt(engine.now), closeTo(1, 1e-9));
    piano.letDownHandOver();
    expect(old.volumeAt(line), closeTo(BarLoopPlayer.handOverLevel, 1e-9));
    await piano.play(
      fakeWav(bar),
      bar,
      fromTheTop: true,
      handOver: true,
      tailFor: (_) async => fakeWav(bar),
    );
    expect(old.stopsAt, line);
    final tail = engine.voices.values.singleWhere((v) => v.name == 'tail.wav');
    expect(tail.volumeAt(line), closeTo(BarLoopPlayer.handOverLevel, 1e-9));
  });

  test('a hand-over carrying the same music on, let down after all while '
      'the new loop waits for the old one\'s tail, goes down by the same '
      'bar line', () async {
    await piano.play(fakeWav(bar), bar, fromTheTop: true);
    engine.advance(bar + ms(400));
    final old = only('piano-loop.wav');
    final wait = piano.beginHandOver(lead: ms(500), letDown: false)!;
    final line = engine.now + wait;
    final tail = Completer<Uint8List>();
    final playing = piano.play(
      fakeWav(bar),
      bar,
      fromTheTop: true,
      handOver: true,
      tailFor: (_) => tail.future,
    );
    // The play waits for the tail of the old loop.
    await pumpEventQueue();
    engine.advance(ms(100));
    expect(old.volumeAt(engine.now), closeTo(1, 1e-9));
    piano.letDownHandOver();
    expect(old.volumeAt(line), closeTo(BarLoopPlayer.handOverLevel, 1e-9));
    tail.complete(fakeWav(bar));
    await playing;
    expect(old.stopsAt, line);
    final rings = engine.voices.values.singleWhere((v) => v.name == 'tail.wav');
    expect(rings.volumeAt(line), closeTo(BarLoopPlayer.handOverLevel, 1e-9));
  });

  test('let down with no hand-over under way, nothing changes', () async {
    await piano.play(fakeWav(bar), bar, fromTheTop: true);
    engine.advance(ms(400));
    final voice = only('piano-loop.wav');
    piano.letDownHandOver();
    engine.advance(bar);
    expect(voice.volumeAt(engine.now), closeTo(1, 1e-9));
  });

  test('a hand-over carrying the same music on keeps its bar line when the '
      'tail is slow: the old loop goes out in a breath', () async {
    await piano.play(fakeWav(bar), bar, fromTheTop: true);
    engine.advance(bar * 2 - ms(300));
    final old = only('piano-loop.wav');
    final wait = piano.beginHandOver(lead: ms(100), letDown: false)!;
    final line = engine.now + wait;
    expect(line, bar * 2);
    final never = Completer<Uint8List>();
    await piano.play(
      fakeWav(bar),
      bar,
      fromTheTop: true,
      handOver: true,
      tailFor: (_) => never.future,
    );
    expect(engine.voices.values.where((v) => v.name == 'tail.wav'), isEmpty);
    final fresh = engine.voices.values.lastWhere(
      (v) => v.name == 'piano-loop.wav',
    );
    // Not the bar line after: the new loop was made for this one.
    expect(fresh.startsAt, line);
    expect(old.stopsAt, line);
    expect(old.volumeAt(line - ms(20)), closeTo(1, 1e-9));
    expect(old.volumeAt(line), closeTo(0, 1e-9));
  });

  test('clicks asked to meet the piano change on its hand-over bar line, '
      'the old ones clicking until then', () async {
    await click.play(fakeWav(bar), bar);
    await piano.play(fakeWav(bar), bar, fromTheTop: true);
    engine.advance(bar + ms(400));
    final oldClick = only('click-loop.wav');
    final wait = piano.beginHandOver(lead: ms(500))!;
    final line = engine.now + wait;
    const faster = Duration(milliseconds: 1500);
    final clicks = click.play(
      fakeWav(faster),
      faster,
      fromTheTop: true,
      atMeeting: true,
    );
    // Let down with the piano by that bar line, waiting for its new loop.
    await Future<void>.delayed(Duration.zero);
    // Down within a beat, not along the wait: the clicks are heard low.
    expect(
      oldClick.volumeAt(engine.now + ms(150)),
      closeTo(BarLoopPlayer.meetingLevel, 1e-9),
    );
    expect(oldClick.volumeAt(line), closeTo(BarLoopPlayer.meetingLevel, 1e-9));
    // The piano's new loop comes in on that same bar line, and so do the
    // clicks.
    await piano.play(fakeWav(faster), faster, fromTheTop: true, handOver: true);
    final start = await clicks;
    expect(start.delay, _near(wait));
    final newPiano = engine.voices.values.lastWhere(
      (v) => v.name == 'piano-loop.wav',
    );
    final newClick = engine.voices.values.lastWhere(
      (v) => v.name == 'click-loop.wav',
    );
    expect(newPiano.startsAt, line);
    expect(newClick.startsAt, line);
    expect(oldClick.stopsAt, line);
  });

  test('clicks wait for a piano that comes in a bar late, low with it '
      'until then', () async {
    await click.play(fakeWav(bar), bar);
    await piano.play(fakeWav(bar), bar, fromTheTop: true);
    engine.advance(bar + ms(400));
    final oldClick = only('click-loop.wav');
    final oldPiano = only('piano-loop.wav');
    final wait = piano.beginHandOver(lead: ms(500))!;
    final line = engine.now + wait;
    const faster = Duration(milliseconds: 1500);
    final clicks = click.play(
      fakeWav(faster),
      faster,
      fromTheTop: true,
      atMeeting: true,
    );
    await Future<void>.delayed(Duration.zero);
    // The piano's new loop is ready only after the bar line it aimed at.
    engine.advance(wait + ms(100));
    expect(
      oldClick.volumeAt(engine.now),
      closeTo(BarLoopPlayer.meetingLevel, 1e-9),
    );
    expect(oldClick.stopsAt, isNull);
    await piano.play(fakeWav(faster), faster, fromTheTop: true, handOver: true);
    await clicks;
    final newPiano = engine.voices.values.lastWhere(
      (v) => v.name == 'piano-loop.wav',
    );
    final newClick = engine.voices.values.lastWhere(
      (v) => v.name == 'click-loop.wav',
    );
    expect(newPiano.startsAt, greaterThan(line));
    expect(newClick.startsAt, newPiano.startsAt);
    expect(oldClick.stopsAt, newPiano.startsAt);
    expect(oldPiano.stopsAt, newPiano.startsAt);
  });

  test('clicks waiting for the piano change on their own when it is '
      'called off', () async {
    await click.play(fakeWav(bar), bar);
    await piano.play(fakeWav(bar), bar, fromTheTop: true);
    engine.advance(bar + ms(400));
    piano.beginHandOver(lead: ms(500));
    const faster = Duration(milliseconds: 1500);
    final clicks = click.play(
      fakeWav(faster),
      faster,
      fromTheTop: true,
      atMeeting: true,
    );
    await Future<void>.delayed(Duration.zero);
    piano.cancelHandOver();
    await clicks;
    final newClick = engine.voices.values.lastWhere(
      (v) => v.name == 'click-loop.wav',
    );
    expect(newClick.startsAt, isNotNull);
  });

  test('after a hand-over has come in, clicks asked to meet the piano '
      'are not let down', () async {
    await click.play(fakeWav(bar), bar);
    await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
    engine.advance(bar + ms(300));
    piano.beginHandOver(lead: ms(500));
    await piano.play(fakeWav(bar * 4), bar, fromTheTop: true, handOver: true);
    // Well past the bar line the new piano came in on.
    engine.advance(bar * 3 + ms(500));
    final oldClick = only('click-loop.wav');
    // A later change the piano does not hand over (a time signature): the
    // clicks come in on the piano's bar line, at their level until then.
    await click.play(fakeWav(bar), bar, fromTheTop: true, atMeeting: true);
    expect(oldClick.volumeAt(engine.now + ms(200)), 1);
    expect(oldClick.stopsAt, isNotNull);
  });

  test('the volume set again during a hand-over does not stop it', () async {
    piano.setVolume(0.8);
    await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
    engine.advance(ms(300));
    final old = only('piano-loop.wav');
    final wait = piano.beginHandOver(lead: ms(500))!;
    final line = engine.now + wait;
    engine.advance(ms(400));
    final down = old.volumeAt(engine.now);
    expect(down, lessThan(0.8));
    // The piano sets its volume before every loop it plays.
    piano.setVolume(0.8);
    expect(old.volumeAt(engine.now), down);
    expect(
      old.volumeAt(line),
      closeTo(0.8 * BarLoopPlayer.handOverLevel, 1e-9),
    );
  });

  test('a second hand-over before the first new loop sounds keeps to '
      'its bar line', () async {
    // The piano alone: its bar lines are its own.
    await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
    engine.advance(ms(300));
    piano.beginHandOver(lead: ms(500));
    await piano.play(
      fakeWav(bar * 4),
      bar,
      fromTheTop: true,
      handOver: true,
      tailFor: (_) async => fakeWav(bar),
    );
    final second = engine.voices.values.lastWhere(
      (v) => v.name == 'piano-loop.wav',
    );
    expect(second.startsAt, bar);
    engine.advance(ms(200));
    // Another change (a style, then a key) before the second has sounded.
    expect(piano.beginHandOver(lead: ms(500)), bar - ms(500));
    await piano.play(
      fakeWav(bar * 4),
      bar,
      fromTheTop: true,
      handOver: true,
      tailFor: (_) async => fakeWav(bar),
    );
    final third = engine.voices.values.lastWhere(
      (v) => v.name == 'piano-loop.wav',
    );
    // On the same bar line, not half a bar after it; the second never
    // sounds, and leaves no tail.
    expect(third.startsAt, bar);
    expect(second.stopsAt, bar);
    expect(
      engine.voices.values.where((v) => v.name == 'tail.wav'),
      hasLength(1),
    );
  });

  test('a new tempo during a hand-over keeps the loop let down, and the '
      'bar line aimed at', () async {
    await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
    engine.advance(ms(300));
    final wait = piano.beginHandOver(lead: ms(500))!;
    final aimed = engine.now + wait;
    // A tempo change asked for before, ready only now: it carries on.
    await piano.play(fakeWav(bar * 4), bar);
    engine.advance(ms(300));
    final carried = engine.voices.values.last;
    // In at the level the hand-over had come down to when the crossfade
    // ended (200 ms into its 1.7 s), not back up at 1.
    expect(
      carried.volumeAt(engine.now),
      closeTo(1 + (BarLoopPlayer.handOverLevel - 1) * 200 / 1700, 1e-6),
    );
    // Then the hand-over's own loop, on the bar line aimed at.
    await piano.play(fakeWav(bar * 4), bar, fromTheTop: true, handOver: true);
    expect(engine.voices.values.last.startsAt, aimed);
  });

  test('a hand-over called off brings the loop back up', () async {
    await piano.play(fakeWav(bar), bar);
    engine.advance(ms(300));
    final voice = only('piano-loop.wav');
    piano.beginHandOver(lead: ms(500));
    engine.advance(ms(850));
    expect(voice.volumeAt(engine.now), lessThan(1));
    piano.cancelHandOver();
    engine.advance(ms(300));
    expect(voice.volumeAt(engine.now), 1);
    expect(voice.stopsAt, isNull);
  });

  test('a new tempo carries on, the two loops crossing over', () async {
    await piano.play(fakeWav(bar), bar);
    engine.advance(ms(500));
    final old = only('piano-loop.wav');
    const faster = Duration(milliseconds: 1600);
    final start = await piano.play(fakeWav(faster), faster);
    // A quarter of the bar in, as before.
    expect(start.position, ms(400));
    final fresh = engine.voices.values.last;
    expect(fresh.volumeAt(engine.now), 0);
    engine.advance(ms(200));
    expect(fresh.volumeAt(engine.now), 1);
    expect(old.volumeAt(engine.now), 0);
    expect(old.isValidAt(engine.now), isFalse);
  });

  test('a new chord carrying on waits for the next pulse', () async {
    await piano.play(fakeWav(bar), bar);
    engine.advance(ms(600));
    final old = only('piano-loop.wav');
    await piano.play(fakeWav(bar), bar, onPulse: ms(500));
    final fresh = engine.voices.values.last;
    // The pulse at 1 s, 400 ms away: the old one gives way 10 ms before.
    final pulse = engine.now + ms(400);
    expect(old.isValidAt(pulse - ms(20)), isTrue);
    expect(old.isValidAt(pulse), isFalse);
    expect(fresh.volumeAt(pulse - ms(20)), 0);
    expect(fresh.volumeAt(pulse), 1);
  });

  group('the player answers for every voice it started until it ends:', () {
    List<String> names() => [
      for (final h in piano.voices) engine.voices[h]!.name,
    ];

    test('a hand-over: the new loop, the old one and its tail', () async {
      await piano.play(fakeWav(bar), bar, fromTheTop: true);
      engine.advance(ms(300));
      final wait = piano.beginHandOver(lead: ms(500))!;
      await piano.play(
        fakeWav(bar),
        bar,
        fromTheTop: true,
        handOver: true,
        tailFor: (_) async => fakeWav(ms(300)),
      );
      expect(
        names(),
        unorderedEquals(['piano-loop.wav', 'piano-loop.wav', 'tail.wav']),
      );
      // The old loop ends on the bar line, its tail 300 ms later.
      engine.advance(wait);
      expect(names(), unorderedEquals(['piano-loop.wav', 'tail.wav']));
      engine.advance(ms(300));
      expect(names(), ['piano-loop.wav']);
    });

    test('a new chord on the pulse: the old loop until then', () async {
      await piano.play(fakeWav(bar), bar);
      engine.advance(ms(600));
      await piano.play(fakeWav(bar), bar, onPulse: ms(500));
      expect(names(), hasLength(2));
      engine.advance(ms(400));
      expect(names(), hasLength(1));
    });

    test('a new tempo: the old loop while the two cross', () async {
      await piano.play(fakeWav(bar), bar);
      engine.advance(ms(500));
      await piano.play(fakeWav(ms(1600)), ms(1600));
      expect(names(), hasLength(2));
      engine.advance(ms(200));
      expect(names(), hasLength(1));
    });
  });

  test('stopped with a tail, the tail plays on from where it was', () async {
    await piano.play(fakeWav(bar), bar);
    engine.advance(ms(700));
    final voice = only('piano-loop.wav');
    Duration? asked;
    await piano.stop(
      tailFor: (at) async {
        asked = at;
        return fakeWav(const Duration(seconds: 3));
      },
    );
    expect(asked, ms(700));
    expect(voice.isValidAt(engine.now), isFalse);
    expect(piano.isPlaying, isFalse);
    final tail = engine.voices.values.singleWhere((v) => v.name == 'tail.wav');
    expect(tail.soundsAt(engine.now), isTrue);
    expect(engine.disposed, isNotEmpty);
  });

  test('a tail made after it would have rung out is not played from its '
      'start', () async {
    await piano.play(fakeWav(bar), bar);
    engine.advance(ms(700));
    await piano.stop(
      tailFor: (at) async {
        // A slow phone: the tail is ready only after its whole length.
        await Future<void>.delayed(const Duration(milliseconds: 400));
        return fakeWav(ms(300));
      },
    );
    expect(
      engine.voices.values.where(
        (v) => v.name == 'tail.wav' && v.soundsAt(engine.now),
      ),
      isEmpty,
      reason: 'the tail would start over, as if the piano played again',
    );
    expect(engine.playing('piano-loop.wav'), isEmpty);
  });
  test('the volume is kept for the loops that follow', () async {
    piano.setVolume(0.5);
    await piano.play(fakeWav(bar), bar);
    expect(only('piano-loop.wav').volumeAt(engine.now), 0.5);
    piano.setVolume(0.8);
    expect(only('piano-loop.wav').volumeAt(engine.now), 0.8);
  });

  test('the fake reads the length from the header', () async {
    final source = await engine.loadMem('x', fakeWav(bar));
    expect(engine.getLength(source), bar);
  });

  test(
    'the fake stops every voice of a sound disposed of, as SoLoud does',
    () async {
      final source = await engine.loadMem('x', fakeWav(bar));
      final now = engine.play(source, looping: true);
      final later = engine.playScheduled(source, bar);
      await engine.disposeSource(source);
      expect(engine.getIsValidVoiceHandle(now), isFalse);
      expect(engine.voices[later]!.soundsAt(bar), isFalse);
    },
  );

  // Each test below catches a slip that once passed every test (the
  // mutation check of 28/11 and 8/12): the line it guards is named.
  group('stricter:', () {
    Iterable<FakeVoice> named(String name) =>
        engine.voices.values.where((v) => v.name == name);

    /// Lets real time go by, as the player's own timers count it (the
    /// disposals, the fade that goes on down), the engine's clock still.
    Future<void> realTime(int millis) =>
        Future<void>.delayed(Duration(milliseconds: millis));

    test(
      'a loop alone with a pre-roll starts that far before its end',
      () async {
        final start = await click.play(fakeWav(bar), bar, preRoll: ms(80));
        expect(start.delay, ms(80));
        expect(only('click-loop.wav').positionAt(engine.now), bar - ms(80));
        engine.advance(ms(80));
        expect(only('click-loop.wav').positionAt(engine.now), Duration.zero);
      },
    );

    test('a new tempo during a hand-over goes on down to the bar line once '
        'it has come in', () async {
      await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
      engine.advance(ms(300));
      final wait = piano.beginHandOver(lead: ms(500))!;
      final aimed = engine.now + wait;
      await piano.play(fakeWav(bar * 4), bar);
      final carried = engine.voices.values.last;
      // In after the 200 ms crossfade, real time as on a phone.
      engine.advance(ms(200));
      await realTime(260);
      expect(
        carried.volumeAt(aimed),
        closeTo(BarLoopPlayer.handOverLevel, 1e-6),
      );
    });

    test('clicks stopped while they wait for the piano let go at the low '
        'level they were let down to', () async {
      await click.play(fakeWav(bar), bar);
      await piano.play(fakeWav(bar), bar, fromTheTop: true);
      engine.advance(bar + ms(400));
      piano.beginHandOver(lead: ms(500));
      final clicks = click.play(
        fakeWav(bar),
        bar,
        fromTheTop: true,
        atMeeting: true,
        tailFor: (_) async => fakeWav(bar),
      );
      await Future<void>.delayed(Duration.zero);
      await piano.play(fakeWav(bar), bar, fromTheTop: true, handOver: true);
      await clicks;
      engine.advance(ms(300));
      await click.stop(tailFor: (_) async => fakeWav(bar));
      final tail = named('tail.wav').singleWhere((v) => v.soundsAt(engine.now));
      expect(tail.soundsAt(engine.now), isTrue);
      expect(
        tail.volumeAt(engine.now),
        closeTo(BarLoopPlayer.meetingLevel, 1e-9),
      );
    });

    test('a loop handed over and stopped before its bar line lets go at '
        'the level it has come down to', () async {
      await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
      engine.advance(ms(300));
      final wait = piano.beginHandOver(lead: ms(500))!;
      await piano.play(
        fakeWav(bar * 4),
        bar,
        fromTheTop: true,
        handOver: true,
        tailFor: (_) async => fakeWav(bar),
      );
      // Half way down.
      engine.advance(wait ~/ 2);
      await piano.stop(tailFor: (_) async => fakeWav(bar));
      final tail = named('tail.wav').singleWhere((v) => v.soundsAt(engine.now));
      expect(
        tail.volumeAt(engine.now),
        closeTo((1 + BarLoopPlayer.handOverLevel) / 2, 1e-3),
      );
      expect(engine.voices.values.where((v) => v.soundsAt(engine.now)), [tail]);
    });

    test('the loop replaced on a bar line plays on until it', () async {
      await click.play(fakeWav(bar), bar);
      await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
      engine.advance(bar + ms(700));
      final old = only('piano-loop.wav');
      await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
      await realTime(30);
      expect(old.soundsAt(engine.now), isTrue);
      expect(old.stopsAt, bar * 2);
    });

    test('stopped between two new chords waiting for the pulse, the chord '
        'heard is let go, not one never heard', () async {
      await piano.play(fakeWav(bar), bar);
      engine.advance(ms(600));
      final asked = <String>[];
      Future<Uint8List> Function(Duration) tailOf(String chord) => (_) async {
        asked.add(chord);
        return fakeWav(bar);
      };
      await piano.play(
        fakeWav(bar),
        bar,
        onPulse: ms(500),
        tailFor: tailOf('A'),
      );
      engine.advance(ms(100));
      await piano.play(
        fakeWav(bar),
        bar,
        onPulse: ms(500),
        tailFor: tailOf('B'),
      );
      await piano.stop(tailFor: tailOf('stop'));
      expect(asked, ['A']);
      expect(
        engine.voices.values
            .where((v) => v.soundsAt(engine.now))
            .map((v) => v.name),
        ['tail.wav'],
      );
    });

    test('stopped between two new loops waiting for the bar line, the loop '
        'heard is let go, not one never heard', () async {
      await click.play(fakeWav(bar), bar);
      await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
      engine.advance(bar + ms(300));
      final asked = <String>[];
      Future<Uint8List> Function(Duration) tailOf(String loop) => (_) async {
        asked.add(loop);
        return fakeWav(bar);
      };
      await piano.play(
        fakeWav(bar * 4),
        bar,
        fromTheTop: true,
        tailFor: tailOf('A'),
      );
      engine.advance(ms(200));
      await piano.play(
        fakeWav(bar * 4),
        bar,
        fromTheTop: true,
        tailFor: tailOf('B'),
      );
      // A's tail on the bar line was made for the second play.
      asked.clear();
      await piano.stop(tailFor: tailOf('stop'));
      expect(asked, ['A']);
      // Past the bar line the new loops were to come in on.
      engine.advance(ms(1600));
      expect(pianoVoicesHeard(engine), ['tail.wav']);
    });

    test('clicks do not take a meeting too close to schedule', () async {
      await click.play(fakeWav(bar), bar);
      await piano.play(fakeWav(bar), bar, fromTheTop: true);
      engine.advance(bar + ms(400));
      piano.beginHandOver(lead: ms(500));
      final clicks = click.play(
        fakeWav(bar),
        bar,
        fromTheTop: true,
        atMeeting: true,
      );
      await Future<void>.delayed(Duration.zero);
      // Said to come in 30 ms from now: too soon to schedule.
      transport.meet(engine.now + ms(30));
      final start = await clicks;
      expect(start.delay, greaterThanOrEqualTo(ms(55)));
      expect(named('click-loop.wav').last.startsAt, bar * 2);
    });

    test('the piano at a new tempo picks up at the clicks\' place, not its '
        'own', () async {
      await click.play(fakeWav(bar), bar);
      await piano.play(fakeWav(bar), bar, fromTheTop: true);
      engine.advance(bar + ms(400));
      const faster = Duration(milliseconds: 1600);
      await click.play(fakeWav(faster), faster);
      // The piano is ready 300 ms later: meanwhile the clicks went on at
      // the new tempo, the old piano at the old.
      engine.advance(ms(300));
      final newClick = named('click-loop.wav').last;
      final start = await piano.play(fakeWav(faster), faster);
      final clickPlace =
          newClick.positionAt(engine.now).inMicroseconds %
          faster.inMicroseconds;
      expect(
        (start.position.inMicroseconds % faster.inMicroseconds - clickPlace)
            .abs(),
        lessThan(1000),
      );
    });

    test('a new chord on a very short pulse still leaves the old one time '
        'to give way', () async {
      await piano.play(fakeWav(bar), bar);
      // 30 ms before a 40 ms pulse.
      engine.advance(ms(630));
      final old = only('piano-loop.wav');
      await piano.play(fakeWav(bar), bar, onPulse: ms(40));
      expect(old.isValidAt(engine.now + ms(50)), isTrue);
    });

    test('the tail of a loop replaced on its own last bar line is made for '
        'its start', () async {
      await click.play(fakeWav(bar), bar);
      await piano.play(fakeWav(bar), bar, fromTheTop: true);
      engine.advance(bar + ms(700));
      final asked = <Duration>[];
      await piano.play(
        fakeWav(bar),
        bar,
        fromTheTop: true,
        tailFor: (at) async {
          asked.add(at);
          return fakeWav(bar);
        },
      );
      expect(asked, [Duration.zero]);
    });

    test('a new loop from its start with nothing to wait for lets the old '
        'one ring out at once', () async {
      await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
      engine.advance(ms(700));
      final old = only('piano-loop.wav');
      await piano.play(
        fakeWav(bar * 4),
        bar,
        fromTheTop: true,
        tailFor: (_) async => fakeWav(bar),
      );
      expect(old.isValidAt(engine.now), isFalse);
      expect(named('tail.wav').single.soundsAt(engine.now), isTrue);
      expect(piano.voices, hasLength(2));
    });

    test(
      'a hand-over whose bar line is now too close takes the next one',
      () async {
        await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
        engine.advance(ms(300));
        final aimed = engine.now + piano.beginHandOver(lead: ms(500))!;
        engine.advance(aimed - engine.now - ms(30));
        await piano.play(
          fakeWav(bar * 4),
          bar,
          fromTheTop: true,
          handOver: true,
        );
        expect(named('piano-loop.wav').last.startsAt, aimed + bar);
      },
    );

    test('stopped during a hand-over, nothing sounds then or later, '
        'not the old loop, the new one or the tail on the bar line', () async {
      await click.play(fakeWav(bar), bar);
      await piano.play(fakeWav(bar * 4), bar, fromTheTop: true);
      engine.advance(bar + ms(300));
      piano.beginHandOver(lead: ms(500));
      await piano.play(
        fakeWav(bar * 4),
        bar,
        fromTheTop: true,
        handOver: true,
        tailFor: (_) async => fakeWav(bar),
      );
      engine.advance(ms(200));
      await piano.stop();
      expect(pianoVoicesHeard(engine), isEmpty);
      engine.advance(bar);
      expect(pianoVoicesHeard(engine), isEmpty);
      expect(piano.voices, isEmpty);
    });

    test('stopped with a tail, the tail rings to its end', () async {
      await piano.play(fakeWav(bar), bar);
      engine.advance(ms(700));
      await piano.stop(tailFor: (_) async => fakeWav(bar));
      await realTime(30);
      final tail = named('tail.wav').single;
      expect(tail.soundsAt(engine.now), isTrue);
      expect(tail.isValidAt(engine.now + bar - ms(10)), isTrue);
    });

    test('a new chord waiting for the pulse leaves the old one ringing '
        'until then', () async {
      await piano.play(fakeWav(bar), bar);
      engine.advance(ms(600));
      final old = only('piano-loop.wav');
      await piano.play(fakeWav(bar), bar, onPulse: ms(500));
      await realTime(30);
      expect(old.soundsAt(engine.now + ms(380)), isTrue);
    });

    test(
      'a new tempo leaves the old loop sounding while the two cross',
      () async {
        await piano.play(fakeWav(bar), bar);
        engine.advance(ms(500));
        final old = only('piano-loop.wav');
        await piano.play(fakeWav(ms(1600)), ms(1600));
        await realTime(30);
        expect(old.soundsAt(engine.now + ms(100)), isTrue);
        expect(old.volumeAt(engine.now + ms(100)), closeTo(0.5, 1e-9));
      },
    );

    test('clicks waiting for the piano and stopped give up at once', () async {
      await click.play(fakeWav(bar), bar);
      await piano.play(fakeWav(bar), bar, fromTheTop: true);
      engine.advance(bar + ms(400));
      piano.beginHandOver(lead: ms(500));
      final clicks = click.play(
        fakeWav(bar),
        bar,
        fromTheTop: true,
        atMeeting: true,
      );
      await Future<void>.delayed(Duration.zero);
      final gaveUp = expectLater(
        clicks.timeout(ms(500)),
        throwsA(isA<LoopNotWanted>()),
      );
      await click.stop();
      await gaveUp;
      expect(engine.playing('click-loop.wav'), isEmpty);
    });

    test('a play overtaken by a stop starts nothing', () async {
      final playing = piano.play(fakeWav(bar), bar);
      final nothing = expectLater(playing, throwsA(isA<LoopNotWanted>()));
      await piano.stop();
      await nothing;
      expect(engine.playing('piano-loop.wav'), isEmpty);
    });
  });
}

/// The piano's voices (tails too) heard now on [engine].
List<String> pianoVoicesHeard(FakeLoopEngine engine) => [
  for (final v in engine.voices.values)
    if (v.name != 'click-loop.wav' && v.soundsAt(engine.now)) v.name,
];

/// Within a few milliseconds of [time]: the delay is counted from when
/// [BarLoopPlayer.play] returns, on the phone's own clock.
Matcher _near(Duration time) => predicate<Duration>(
  (d) => (d - time).abs() < const Duration(milliseconds: 5),
  'within 5 ms of $time',
);
