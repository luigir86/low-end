import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/features/harmony/harmony.dart';
import 'package:low_end/features/harmony/harmony_controller.dart';

void main() {
  keyTests();
  late SilentToneOutput output;
  late HarmonyController harmony;

  setUp(() {
    output = SilentToneOutput();
    harmony = HarmonyController(output);
  });

  test('a note key plays, switches and stops', () async {
    await harmony.tapNote(2); // D
    expect(harmony.isPlaying, isTrue);
    // Always octave 3: D3.
    expect(output.frequencies.single, closeTo(146.83, 0.01));

    await harmony.tapNote(9); // Another key switches to A3.
    expect(harmony.isPlaying, isTrue);
    expect(output.frequencies.single, closeTo(220, 0.01));

    await harmony.tapNote(9); // The lit key again stops it.
    expect(harmony.isPlaying, isFalse);
    expect(output.frequencies, isEmpty);
  });

  test('plays chords in pure intervals', () async {
    harmony.setVoicing(HarmonyVoicing.chord);
    await harmony.start();
    final root = harmony.frequency;
    expect(output.frequencies, [root, root * 5 / 4, root * 3 / 2]);

    harmony.setChord(ChordQuality.minor);
    await _settle();
    expect(output.frequencies, [root, root * 6 / 5, root * 3 / 2]);

    harmony.setChord(ChordQuality.dominant);
    await _settle();
    expect(output.frequencies, [
      root,
      root * 5 / 4,
      root * 3 / 2,
      root * 16 / 9,
    ]);

    harmony.setVoicing(HarmonyVoicing.root);
    await _settle();
    expect(output.frequencies, [root]);
  });

  test('retunes while playing when the reference pitch changes', () async {
    await harmony.start();
    harmony.setReferencePitch(442);
    await _settle();
    expect(
      output.frequencies.single,
      closeTo(221, 0.001),
    ); // A3, with A4 at 442
  });

  test('names the other notes of the chord', () {
    harmony.setPitchClass(9); // A
    expect(harmony.heardTones, isEmpty, reason: 'root only');
    harmony.setVoicing(HarmonyVoicing.chord);
    expect(harmony.heardTones, {1, 4}); // C# and E
    harmony.setChord(ChordQuality.minor);
    expect(harmony.heardTones, {0, 4}); // C and E
    harmony.setChord(ChordQuality.dominant);
    expect(harmony.heardTones, {1, 4, 7}); // C#, E and G
  });
}

/// Lets queued sound changes reach the output: the controller applies them
/// one after the other (see HarmonyController._sync).
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void keyTests() {
  late HarmonyController harmony;
  setUp(() => harmony = HarmonyController(SilentToneOutput()));

  test('only a progression shows a key, with its seven notes', () async {
    expect(harmony.music.keyNotes, isEmpty);
    harmony.setVoicing(HarmonyVoicing.progression);
    await harmony.tapNote(0); // C major: the white keys.
    expect(harmony.music.keyNotes, {0, 2, 4, 5, 7, 9, 11});
    await harmony.tapNote(9); // A minor would share them, but it is major here.
    expect(harmony.music.keyNotes, {9, 11, 1, 2, 4, 6, 8});
    harmony.setProgression(Progression.minorTwoFiveOne);
    expect(harmony.music.keyNotes, {9, 11, 0, 2, 4, 5, 7}); // A natural minor.
  });

  test('the notes of the key are written with a letter each', () async {
    harmony.setVoicing(HarmonyVoicing.progression);
    harmony.toggleSpelling(6); // G♭ rather than F♯.
    await harmony.tapNote(6);
    // G♭ major has C♭ (letter 0) and not B, and F (3) and not E♯.
    expect(harmony.music.keyLetterOf(6), 4); // G
    expect(harmony.music.keyLetterOf(11), 0); // C♭
    expect(harmony.music.keyLetterOf(5), 3); // F
    expect(harmony.music.keyLetterOf(0), isNull); // C is not in the key
  });
}
