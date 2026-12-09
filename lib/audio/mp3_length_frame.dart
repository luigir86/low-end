import 'dart:typed_data';

/// An MP3 whose length Safari can tell: `frame` goes before the file's
/// bytes from `audioStart` on (its ID3v2 tag, if any, is left out).
typedef Mp3LengthFrame = ({Uint8List frame, int audioStart});

/// A silent "Info" (or "Xing") frame that says how many frames and bytes an
/// MP3 holds, for an MP3 that has none: null when [bytes] is not an MP3 of
/// layer III, already has one (Xing, Info or VBRI) or is too short.
///
/// Without such a frame Safari on the iPhone never tells the length of an
/// MP3 chosen in the Files app, so the Player waited for it for ever (a
/// colleague's MP3 of 2023, 9/12/2026). Android reckons the length itself.
/// The frame is what LAME and ffmpeg write: a frame of the same kind as the
/// first, with its side information all zero (silence, as for every
/// decoder), then the tag. "Info" for a constant bitrate, "Xing" otherwise.
Mp3LengthFrame? mp3LengthFrame(Uint8List bytes) {
  final audioStart = _afterId3(bytes);
  final first = _Header.at(bytes, audioStart);
  if (first == null) return null;
  if (_hasLengthTag(bytes, audioStart, first)) return null;

  var frames = 0;
  var constant = true;
  var at = audioStart;
  while (true) {
    final header = _Header.at(bytes, at);
    if (header == null || at + header.length > bytes.length) break;
    if (header.bitrateIndex != first.bitrateIndex) constant = false;
    frames++;
    at += header.length;
  }
  // A few frames could be chance: no sure MP3.
  if (frames < 4) return null;

  // The first frame's kind, with no CRC and no padding byte.
  final header = Uint8List.fromList([
    0xFF,
    bytes[audioStart + 1] | 0x01,
    bytes[audioStart + 2] & 0xFD,
    bytes[audioStart + 3],
  ]);
  final kind = _Header.at(header, 0)!;
  final tagAt = 4 + kind.sideInfoLength;
  if (kind.length < tagAt + 16) return null;
  final frame = Uint8List(kind.length)..setAll(0, header);
  frame.setAll(tagAt, (constant ? 'Info' : 'Xing').codeUnits);
  final data = ByteData.sublistView(frame);
  // Flags: the number of frames and the number of bytes follow.
  data.setUint32(tagAt + 4, 0x03);
  data.setUint32(tagAt + 8, frames);
  data.setUint32(tagAt + 12, kind.length + at - audioStart);
  return (frame: frame, audioStart: audioStart);
}

/// Where the audio starts: after the ID3v2 tag at the start, if any.
int _afterId3(Uint8List bytes) {
  if (bytes.length < 10 ||
      bytes[0] != 0x49 || // I
      bytes[1] != 0x44 || // D
      bytes[2] != 0x33) {
    // 3
    return 0;
  }
  final size =
      (bytes[6] & 0x7F) << 21 |
      (bytes[7] & 0x7F) << 14 |
      (bytes[8] & 0x7F) << 7 |
      (bytes[9] & 0x7F);
  // A footer (2.4) adds ten bytes.
  final footer = bytes[5] & 0x10 != 0 ? 10 : 0;
  return 10 + size + footer;
}

/// A Xing or Info tag after the side information, or a VBRI tag 32 bytes
/// after the header, in the first frame.
bool _hasLengthTag(Uint8List bytes, int start, _Header first) {
  bool says(int at, String word) =>
      at + 4 <= bytes.length && String.fromCharCodes(bytes, at, at + 4) == word;
  final crc = bytes[start + 1] & 0x01 == 0 ? 2 : 0;
  final xing = start + 4 + crc + first.sideInfoLength;
  return says(xing, 'Xing') || says(xing, 'Info') || says(start + 36, 'VBRI');
}

/// The four bytes that start an MP3 frame of layer III.
class _Header {
  _Header._(this.bitrateIndex, this.length, this.sideInfoLength);

  final int bitrateIndex;

  /// The whole frame, header included, in bytes.
  final int length;

  /// The side information after the header (and the CRC, if any).
  final int sideInfoLength;

  static const _bitrates1 = [
    0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, //
  ];
  static const _bitrates2 = [
    0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, //
  ];
  static const _rates = [44100, 48000, 32000];

  static _Header? at(Uint8List bytes, int at) {
    if (at < 0 || at + 4 > bytes.length) return null;
    final b1 = bytes[at + 1], b2 = bytes[at + 2], b3 = bytes[at + 3];
    if (bytes[at] != 0xFF || b1 & 0xE0 != 0xE0) return null;
    final version = (b1 >> 3) & 0x03; // 3 MPEG-1, 2 MPEG-2, 0 MPEG-2.5
    final layer = (b1 >> 1) & 0x03; // 1 layer III
    final bitrateIndex = b2 >> 4;
    final rateIndex = (b2 >> 2) & 0x03;
    if (version == 1 || layer != 1) return null;
    if (bitrateIndex == 0 || bitrateIndex == 15 || rateIndex == 3) return null;
    final mpeg1 = version == 3;
    final bitrate = (mpeg1 ? _bitrates1 : _bitrates2)[bitrateIndex] * 1000;
    final rate = _rates[rateIndex] >> (mpeg1 ? 0 : (version == 2 ? 1 : 2));
    final padding = (b2 >> 1) & 0x01;
    final length = (mpeg1 ? 144 : 72) * bitrate ~/ rate + padding;
    final mono = b3 >> 6 == 3;
    final sideInfo = mpeg1 ? (mono ? 17 : 32) : (mono ? 9 : 17);
    return _Header._(bitrateIndex, length, sideInfo);
  }
}
