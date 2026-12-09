// The frame that tells Safari the length of an MP3 (mp3_length_frame.dart),
// on MP3s built here frame by frame.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/mp3_length_frame.dart';

/// MPEG-1 layer III, 48 kHz, no CRC; [bitrateIndex] 10 is 160 kbit/s
/// (480 bytes a frame), 9 is 128 kbit/s (384 bytes).
List<int> _frame({int bitrateIndex = 10, bool mono = false}) {
  final length =
      144 * [0, 0, 0, 0, 0, 0, 0, 0, 0, 128, 160][bitrateIndex] * 1000 ~/ 48000;
  return [
    0xFF,
    0xFB,
    bitrateIndex << 4 | 1 << 2,
    mono ? 0xC4 : 0x44,
    ...List.filled(length - 4, 0x55),
  ];
}

/// An ID3v2.3 tag of [body] bytes, as iTunes writes before the audio.
List<int> _id3(int body) => [
  ...'ID3'.codeUnits,
  3,
  0,
  0,
  (body >> 21) & 0x7F,
  (body >> 14) & 0x7F,
  (body >> 7) & 0x7F,
  body & 0x7F,
  ...List.filled(body, 0),
];

String _word(Uint8List bytes, int at) =>
    String.fromCharCodes(bytes.sublist(at, at + 4));

int _uint(Uint8List bytes, int at) => ByteData.sublistView(bytes).getUint32(at);

void main() {
  test('a constant-bitrate MP3 with an ID3 tag gets an Info frame', () {
    final audio = [for (var i = 0; i < 100; i++) ..._frame()];
    final made = mp3LengthFrame(Uint8List.fromList([..._id3(421), ...audio]))!;
    expect(made.audioStart, 431);
    final frame = made.frame;
    expect(frame.length, 480);
    expect(frame.sublist(0, 4), [0xFF, 0xFB, 0xA4, 0x44]);
    // Side information all zero: a silent frame.
    expect(frame.sublist(4, 36), everyElement(0));
    expect(_word(frame, 36), 'Info');
    expect(_uint(frame, 40), 3);
    expect(_uint(frame, 44), 100);
    expect(_uint(frame, 48), 480 + audio.length);
  });

  test('a variable bitrate says Xing, and a mono one moves the tag', () {
    final made = mp3LengthFrame(
      Uint8List.fromList([
        for (var i = 0; i < 10; i++)
          ..._frame(bitrateIndex: 9 + i % 2, mono: true),
      ]),
    )!;
    expect(made.audioStart, 0);
    expect(made.frame.length, 384);
    expect(_word(made.frame, 4 + 17), 'Xing');
    expect(_uint(made.frame, 4 + 17 + 8), 10);
  });

  test('padding bytes and a trailing ID3v1 tag are counted right', () {
    final padded = _frame()..add(0);
    padded[2] |= 0x02;
    final made = mp3LengthFrame(
      Uint8List.fromList([
        ..._frame(),
        ...padded,
        ..._frame(),
        ..._frame(),
        ...'TAG'.codeUnits,
        ...List.filled(125, 0),
      ]),
    )!;
    expect(_uint(made.frame, 44), 4);
    expect(_uint(made.frame, 48), 480 + 4 * 480 + 1);
  });

  test('an MP3 that already tells its length is left as it is', () {
    final xing = _frame();
    xing.setAll(36, 'Xing'.codeUnits);
    final audio = [for (var i = 0; i < 10; i++) ..._frame()];
    expect(mp3LengthFrame(Uint8List.fromList([...xing, ...audio])), isNull);
    final info = _frame();
    info.setAll(36, 'Info'.codeUnits);
    expect(
      mp3LengthFrame(Uint8List.fromList([..._id3(20), ...info, ...audio])),
      isNull,
    );
    final vbri = _frame();
    vbri.setAll(36, 'VBRI'.codeUnits);
    expect(mp3LengthFrame(Uint8List.fromList([...vbri, ...audio])), isNull);
  });

  test('what is not an MP3 is left as it is', () {
    expect(mp3LengthFrame(Uint8List(0)), isNull);
    expect(
      mp3LengthFrame(Uint8List.fromList('RIFF....WAVE'.codeUnits)),
      isNull,
    );
    // Two frames could be chance.
    expect(
      mp3LengthFrame(Uint8List.fromList([..._frame(), ..._frame()])),
      isNull,
    );
    // AAC in ADTS has the same sync word, with layer 0.
    final adts = _frame()..[1] = 0xF1;
    expect(
      mp3LengthFrame(Uint8List.fromList([for (var i = 0; i < 8; i++) ...adts])),
      isNull,
    );
  });
}
