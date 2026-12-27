import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/loop_transport.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';
import 'package:low_end/features/metronome/metronome_controller.dart';
import 'package:low_end/features/metronome/subdivision.dart';
import 'package:low_end/features/metronome/time_signature.dart';
import 'package:low_end/features/songs/example_song.dart';

void main() {
  group('changing song while it plays', () {
    testWidgets(
      'the old song fades to its bar line, then the new one comes in',
      (tester) async {
        final piano = _LoggingPiano();
        final metronome = MetronomeController(SilentClickOutput());
        final harmony = HarmonyController(
          SilentToneOutput(),
          piano: piano,
          clock: metronome,
        );
        ExampleSong song(String title) =>
            exampleSongs.singleWhere((s) => s.title == title);
        applySong(
          song('Autumn Leaves'),
          harmony: harmony,
          metronome: metronome,
        );
        harmony.start();
        await tester.pump(const Duration(seconds: 3));
        expect(piano.log, ['play walking 112']);
        piano.log.clear();

        applySong(song('Stand by Me'), harmony: harmony, metronome: metronome);
        // The old song goes on, fading, and the beats to its bar line are
        // counted (RF-ARM-15): one change for the whole song.
        await tester.pump(const Duration(milliseconds: 100));
        expect(harmony.isPlaying, isTrue);
        expect(harmony.isStarting, isFalse);
        expect(harmony.step, 0);
        expect(piano.handOvers, 1);
        expect(harmony.beatsLeft, isNotNull);
        await tester.pump(const Duration(seconds: 1));
        // Only the new song, at its own tempo, handed over without a stop.
        expect(piano.log, ['play beat 118 patient']);
        expect(piano.handOver, isTrue);
        expect(harmony.isStarting, isFalse);

        harmony.stop();
        await tester.pump(const Duration(seconds: 1));
        harmony.dispose();
        metronome.dispose();
      },
    );

    testWidgets(
      'with the metronome playing, the clicks change with the piano on the '
      'bar line, not at the touch',
      (tester) async {
        final piano = _LoggingPiano();
        final clicks = SilentClickOutput();
        final metronome = MetronomeController(clicks);
        final harmony = HarmonyController(
          SilentToneOutput(),
          piano: piano,
          clock: metronome,
        );
        ExampleSong song(String title) =>
            exampleSongs.singleWhere((s) => s.title == title);
        applySong(
          song('Autumn Leaves'),
          harmony: harmony,
          metronome: metronome,
        );
        metronome.start();
        harmony.start();
        await tester.pump(const Duration(seconds: 3));
        final plays = clicks.plays;
        piano.log.clear();

        applySong(song('I Got Rhythm'), harmony: harmony, metronome: metronome);
        await tester.pump(const Duration(milliseconds: 100));
        // One new bar for the whole song, asked to come in with the
        // piano's new loop, from its "one".
        expect(clicks.plays, plays + 1);
        expect(clicks.atMeeting, isTrue);
        expect(clicks.fromTheTop, isTrue);
        expect(metronome.signature, song('I Got Rhythm').signature);
        expect(metronome.soundingBpm, song('I Got Rhythm').bpm);
        expect(piano.handOvers, 1);
        await tester.pump(const Duration(seconds: 1));
        // The piano's new loop at the new tempo, handed over.
        expect(piano.log, hasLength(1));
        expect(piano.handOver, isTrue);

        harmony.stop();
        metronome.stop();
        await tester.pump(const Duration(seconds: 1));
        harmony.dispose();
        metronome.dispose();
      },
    );

    testWidgets('with the harmony stopped, the metronome changes at once', (
      tester,
    ) async {
      final clicks = SilentClickOutput();
      final metronome = MetronomeController(clicks);
      final harmony = HarmonyController(
        SilentToneOutput(),
        piano: _LoggingPiano(),
        clock: metronome,
      );
      metronome.start();
      await tester.pump(const Duration(milliseconds: 100));
      applySong(
        exampleSongs.singleWhere((s) => s.title == 'I Got Rhythm'),
        harmony: harmony,
        metronome: metronome,
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(clicks.atMeeting, isFalse);
      metronome.stop();
      await tester.pump(const Duration(milliseconds: 100));
      harmony.dispose();
      metronome.dispose();
    });

    test('not playing, a song plays nothing', () async {
      final piano = _LoggingPiano();
      final metronome = MetronomeController(SilentClickOutput());
      final harmony = HarmonyController(
        SilentToneOutput(),
        piano: piano,
        clock: metronome,
      );
      addTearDown(harmony.dispose);
      addTearDown(metronome.dispose);
      applySong(exampleSongs.first, harmony: harmony, metronome: metronome);
      await Future<void>.delayed(Duration.zero);
      expect(piano.log, isEmpty);
      expect(harmony.isPlaying, isFalse);
    });
  });

  group('a song is a whole preset, as an object', () {
    test('every example song reads back the same from JSON', () {
      for (final song in exampleSongs) {
        final back = ExampleSong.fromJson(song.toJson());
        expect(back.toJson(), song.toJson(), reason: song.title);
        expect(back.signature, same(song.signature), reason: song.title);
      }
    });

    test('the JSON uses the names of the actions', () {
      final tuneUp = exampleSongs.singleWhere((s) => s.title == 'Tune Up');
      expect(tuneUp.toJson(), {
        'title': 'Tune Up',
        'artist': 'Miles Davis',
        'key': 2,
        'progression': 'twoFiveOne',
        'bpm': 120,
        'style': 'walking',
        'signature': '4/4',
      });
    });

    test('a song made elsewhere can carry its metronome settings', () {
      final waltz = ExampleSong.fromJson({
        'title': 'My waltz',
        'key': 7,
        'progression': 'blues',
        'bpm': 90,
        'style': 'arpeggio',
        'signature': '3/4',
        'subdivision': 'swing_eighths',
        'backbeat': false,
      });
      expect(waltz.artist, '');
      expect(waltz.signature, TimeSignature.threeFour);
      expect(waltz.subdivision, Subdivision.swungEighths);
      expect(ExampleSong.fromJson(waltz.toJson()).toJson(), waltz.toJson());

      final harmony = HarmonyController(
        SilentToneOutput(),
        piano: SilentPianoOutput(),
      );
      final metronome = MetronomeController(SilentClickOutput());
      addTearDown(harmony.dispose);
      addTearDown(metronome.dispose);
      metronome.setBackbeat(true);
      applySong(waltz, harmony: harmony, metronome: metronome);
      expect(metronome.signature, TimeSignature.threeFour);
      expect(metronome.bpm, 90);
      expect(metronome.subdivision, Subdivision.swungEighths);
      expect(metronome.backbeat, isFalse);
      expect(harmony.style, HarmonyStyle.arpeggio);
      expect(harmony.music.note.pitchClass, 7);

      // A song without them leaves the player's.
      metronome.setBackbeat(true);
      applySong(exampleSongs.first, harmony: harmony, metronome: metronome);
      expect(metronome.subdivision, Subdivision.swungEighths);
      expect(metronome.backbeat, isTrue);
      expect(metronome.signature, TimeSignature.fourFour);
    });

    test('a wrong song says which field is wrong', () {
      final good = exampleSongs.first.toJson();
      for (final (field, value) in [
        ('title', null),
        ('key', 12),
        ('key', 'A'),
        ('bpm', 0),
        ('progression', 'nope'),
        ('style', 'tone'),
        ('signature', '4/3'),
        ('subdivision', 'eighths!'),
        ('backbeat', 'yes'),
      ]) {
        expect(
          () => ExampleSong.fromJson({...good, field: value}),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              contains('"$field"'),
            ),
          ),
          reason: '$field = $value',
        );
      }
    });
  });
}

/// A piano that notes what it is asked to do, and takes a while to get each
/// loop ready, as rendering does.
class _LoggingPiano extends SilentPianoOutput {
  final log = <String>[];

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
    log.add('play ${style.name} $bpm${patient ? ' patient' : ''}');
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return super.play(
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
  }

  @override
  Future<void> stop() {
    log.add('stop');
    return super.stop();
  }
}
