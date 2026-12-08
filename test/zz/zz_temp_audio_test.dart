import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/piano_output.dart';
import 'package:low_end/audio/piano_sound.dart';
import 'package:low_end/audio/temperament.dart';
import 'package:low_end/features/metronome/time_signature.dart';
import 'package:low_end/features/harmony/harmony.dart';

class _Disk extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(await File(key).readAsBytes());
}

Future<Float32List> _ffmpeg(Uint8List flac, int frames) async {
  final dir = await Directory.systemTemp.createTemp('flac');
  final f = File('${dir.path}/x.flac')..writeAsBytesSync(flac);
  final r = await Process.run('ffmpeg', [
    '-v', 'error', '-i', f.path, '-f', 'f32le', '-ac', '1', '-ar', '48000', '-',
  ], stdoutEncoding: null);
  dir.deleteSync(recursive: true);
  final bytes = Uint8List.fromList(r.stdout as List<int>);
  return Float32List.sublistView(bytes);
}

/// Stand by Me as Harmony plays it: A F♯m D E7, one per bar, piano on every
/// beat, 118 bpm, voiced as DroneController._pianoChords does.
List<PianoChord> standByMe() {
  const bass = 48, floor = 60;
  List<int> chord(int root, List<int> semis) {
    final upper = [for (final s in semis) floor + (root + s - floor) % 12]..sort();
    return [bass + root, ...upper];
  }
  return [
    chord(9, [0, 4, 7]),
    chord(6, [0, 3, 7]),
    chord(2, [0, 4, 7]),
    chord(4, [0, 4, 7, 10]),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final out = Directory('/tmp/temp-demo/sbm')..createSync(recursive: true);
  final library = PianoLibrary(_ffmpeg, bundle: _Disk());
  final cases = [
    ('1_equabile', Temperament.equal, 0),
    ('2_vallotti_do', Temperament.vallotti, 0),
    ('3_werckmeister_do', Temperament.werckmeister3, 0),
    ('4_mesotonico_do', Temperament.meantone, 0),
    ('5_pitagorico_do', Temperament.pythagorean, 0),
    ('6_mesotonico_la', Temperament.meantone, 9),
    ('7_pitagorico_la', Temperament.pythagorean, 9),
  ];
  test('stand by me', () async {
    final samples = await library.forChords(standByMe());
    for (final (name, t, start) in cases) {
      previewTemperament = t;
      previewStart = start;
      final wav = PianoSound.loopWav(
        samples: samples,
        chords: standByMe(),
        style: PianoStyle.beat,
        bpm: 118,
        signature: TimeSignature.fourFour,
      ).wav;
      File('${out.path}/$name.wav').writeAsBytesSync(wav);
    }
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('sweet home chicago', () async {
    final song = exampleSongs.firstWhere((s) => s.title == 'Sweet Home Chicago');
    const bass = 48, floor = 60;
    final chords = [
      for (final st in song.progression.steps)
        () {
          final root = (song.pitchClass + st.offset) % 12;
          final upper = [for (final x in st.quality.semitones) floor + (root + x - floor) % 12]..sort();
          return <int>[bass + root, ...upper];
        }(),
    ];
    final o = Directory('/tmp/temp-demo/shc')..createSync(recursive: true);
    final samples = await library.forChords(chords);
    for (final (name, t, start) in [
      ('1_equabile', Temperament.equal, 0),
      ('2_vallotti_do', Temperament.vallotti, 0),
      ('3_mesotonico_do', Temperament.meantone, 0),
      ('4_mesotonico_mi', Temperament.meantone, 4),
    ]) {
      previewTemperament = t;
      previewStart = start;
      final wav = PianoSound.loopWav(
        samples: samples,
        chords: chords,
        style: PianoStyle.beat,
        bpm: song.bpm,
        signature: TimeSignature.fourFour,
      ).wav;
      File('${o.path}/$name.wav').writeAsBytesSync(wav);
    }
    print([for (final c in chords) c]);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
