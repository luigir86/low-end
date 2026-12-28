// The QR code of a song: any reader must find the link in it, also after a
// chat has squeezed the picture.

import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/features/harmony/giro_text.dart';
import 'package:low_end/features/metronome/time_signature.dart';
import 'package:low_end/features/songs/song.dart';
import 'package:low_end/features/songs/song_pictures_io.dart';
import 'package:low_end/features/songs/song_qr.dart';
import 'package:material_ui/material_ui.dart';

final _ballad = Song(
  title: 'Ballad',
  artist: 'Low End',
  pitchClass: 7,
  giro: giroFromText('I | vi | IV V | I'),
  bpm: 72,
);

/// As long as a song can be, with letters a link writes in six signs.
final _longest = Song(
  title: 'è' * Song.titleLength,
  artist: 'è' * Song.titleLength,
  pitchClass: 6,
  giro: giroFromText(List.filled(12, 'bVIImaj7 bviim7').join(' | ')),
  bpm: 172,
  signature: TimeSignature.twelveEight,
);

/// [picture] drawn on a screen of [size], [width] wide and turned a little,
/// as in a screenshot or a photo.
Future<Uint8List> _on(
  Uint8List picture,
  Size size, {
  required double width,
  double turn = 0,
}) async {
  final codec = await ui.instantiateImageCodec(picture);
  final image = (await codec.getNextFrame()).image;
  final recorder = ui.PictureRecorder();
  final scale = width / image.width;
  Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = const Color(0xFF18140F))
    ..translate(size.width / 2, size.height / 2)
    ..rotate(turn)
    ..scale(scale)
    ..drawImage(
      image,
      Offset(-image.width / 2, -image.height / 2),
      Paint()..filterQuality = FilterQuality.medium,
    );
  final drawn = await recorder.endRecording().toImage(
    size.width.round(),
    size.height.round(),
  );
  final data = await drawn.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ui.Image mark;
  setUpAll(() async => mark = await loadSongQrMark());

  test('has the song in it, short or as long as it can be', () async {
    for (final song in [_ballad, _longest]) {
      expect(await songFromPicture(await songPicture(song, mark)), song);
    }
  });

  test('is read in a screenshot, small and not quite straight', () async {
    final picture = await songPicture(_ballad, mark);
    for (final (width, turn) in [(1080.0, 0.0), (420.0, 0.0), (800.0, 0.12)]) {
      final shot = await _on(
        picture,
        const Size(1080, 2340),
        width: width,
        turn: turn,
      );
      expect(await songFromPicture(shot), _ballad, reason: '$width $turn');
    }
  });

  test('is read in a photo larger than it needs', () async {
    final photo = await _on(
      await songPicture(_ballad, mark),
      const Size(3000, 4000),
      width: 1800,
    );
    expect(await songFromPicture(photo), _ballad);
  });

  test('a picture without one, or that is no picture, has no song', () async {
    final none = await _on(
      await songPicture(_ballad, mark),
      const Size(400, 400),
      width: 20,
    );
    expect(await songFromPicture(none), isNull);
    expect(await songFromPicture(Uint8List(0)), isNull);
    expect(await songFromPicture(Uint8List.fromList([1, 2, 3])), isNull);
  });

  test('goes through the Android channel, both ways', () async {
    const channel = MethodChannel('low_end/song_pictures');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'pick' => Uint8List.fromList([1]),
        'ready' => <Object?>[
          Uint8List.fromList([2]),
          null,
        ],
        'share' => throw PlatformException(code: 'share'),
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final pictures = SystemSongPictures(android: true);
    expect(await pictures.pick(), [1]);
    expect(await pictures.received.take(2).toList(), [
      [2],
      null,
    ]);
    // A picture that cannot be shared: the message goes alone.
    expect(
      await pictures.share(Uint8List(1), name: 'Ballad', text: 'x'),
      isFalse,
    );
    expect((calls.last.arguments as Map)['name'], 'Ballad');
  });
}
