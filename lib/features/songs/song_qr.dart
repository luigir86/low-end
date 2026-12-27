import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';
import 'package:zxing2/qrcode.dart';

import '../../app/brand.dart';
import '../../app/style.dart';
import '../../audio/off_thread.dart';
import 'song.dart';
import 'song_link.dart';

// A song as a QR code: the same link the message has, in ebony on ivory with
// the bronze lion in the middle. Any phone's camera opens it; Low End also
// reads it in a picture, which is how it arrives in a chat.

/// The lion of the middle, for [SongQrPainter] and [songPicture].
Future<ui.Image> loadSongQrMark() async {
  final data = await rootBundle.load(LowEndBrand.mark);
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

/// The squares of the code of [song]. A quarter of them may be lost: more
/// than the lion hides, and what is left is for a chat that squeezes the
/// picture. The highest correction would make the squares smaller, which
/// harms more than it helps.
QrImage songQr(Song song) => QrImage(
  QrCode(
    payload: QrPayload.fromString(songLink(song)),
    errorCorrectLevel: QrErrorCorrectLevel.quartile,
  ),
);

/// Paints a [songQr] with the ground around it that a reader needs. Dark on
/// light, whatever the theme: many readers do not see the opposite.
class SongQrPainter extends CustomPainter {
  const SongQrPainter({
    required this.code,
    required this.mark,
    this.pixelRatio = 1,
  });

  final QrImage code;

  /// The lion, or null while it is loaded.
  final ui.Image? mark;

  /// The pixels of the screen in a unit of the canvas: every square is a
  /// whole number of them, so its edges are sharp.
  final double pixelRatio;

  /// The empty squares the standard asks for on each side.
  static const _quiet = 4;

  /// The disc of the lion, in the width of the code: about a twentieth of
  /// its squares.
  static const _discRadius = 0.12;

  /// Where the lion is in its picture, which has empty room around it.
  static const _lion = Rect.fromLTRB(293, 219, 572, 645);

  @override
  void paint(Canvas canvas, Size size) {
    const palette = LowEndBrand.palette;
    final ground = Paint()..color = palette.light;
    final ink = Paint()..color = palette.dark;
    canvas.drawRect(Offset.zero & size, ground);

    final count = code.moduleCount;
    final side = size.shortestSide;
    final module = math.max(
      1 / pixelRatio,
      (side * pixelRatio / (count + 2 * _quiet)).floorToDouble() / pixelRatio,
    );
    double start(double room) =>
        ((room - module * count) / 2 * pixelRatio).roundToDouble() / pixelRatio;
    final origin = Offset(start(size.width), start(size.height));

    final squares = Path();
    for (var row = 0; row < count; row++) {
      for (var column = 0; column < count; column++) {
        if (!code.isDark(row, column)) continue;
        final from = column;
        while (column + 1 < count && code.isDark(row, column + 1)) {
          column++;
        }
        squares.addRect(
          Rect.fromLTWH(
            origin.dx + from * module,
            origin.dy + row * module,
            (column - from + 1) * module,
            module,
          ),
        );
      }
    }
    canvas.drawPath(squares, ink..isAntiAlias = false);

    final width = module * count;
    final middle = origin + Offset(width / 2, width / 2);
    final radius = width * _discRadius;
    canvas
      ..drawCircle(middle, radius + module, ground)
      ..drawCircle(middle, radius, Paint()..color = palette.dark);
    if (mark case final mark?) {
      canvas.drawImageRect(
        mark,
        _lion,
        Rect.fromCenter(
          center: middle,
          width: radius * 1.45 * _lion.width / _lion.height,
          height: radius * 1.45,
        ),
        Paint()
          ..colorFilter = ColorFilter.mode(palette.accent, BlendMode.srcIn)
          ..filterQuality = FilterQuality.medium,
      );
    }
  }

  @override
  bool shouldRepaint(SongQrPainter old) =>
      old.code != code || old.mark != mark || old.pixelRatio != pixelRatio;
}

/// The picture that is sent, a PNG: the code of [song] with its title and
/// artist under it, in the [fontFamily] of the app.
Future<Uint8List> songPicture(
  Song song,
  ui.Image mark, {
  String? fontFamily,
}) async {
  // Laid out as on a phone, then drawn three times as large.
  const width = 360.0;
  const scale = 3.0;
  const margin = 24.0;
  TextPainter words(String text, double size, FontWeight weight) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: LowEndBrand.palette.dark,
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width - 2 * margin);
  final lines = [
    words(song.title, LowEndType.headline, FontWeight.bold),
    if (song.artist.isNotEmpty)
      words(song.artist, LowEndType.body, FontWeight.normal),
  ];
  final height = lines.fold(width + margin, (sum, line) => sum + line.height);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..scale(scale)
    ..drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = LowEndBrand.palette.light,
    );
  SongQrPainter(
    code: songQr(song),
    mark: mark,
    pixelRatio: scale,
  ).paint(canvas, const Size.square(width));
  var top = width;
  for (final line in lines) {
    line.paint(canvas, Offset((width - line.width) / 2, top));
    top += line.height;
    line.dispose();
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    (width * scale).round(),
    (height * scale).round(),
  );
  picture.dispose();
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// The song in the QR code of [picture] (a PNG, a JPEG, whatever the phone
/// can show), or null when it has none, or one that is no song. Throws a
/// [FormatException] when it is a song that cannot be read.
Future<Song?> songFromPicture(Uint8List picture) async {
  final (int, int, ByteData?) read;
  try {
    read = await _pixels(picture);
  } on Object catch (error) {
    debugPrint('A picture could not be opened: $error');
    return null;
  }
  final (width, height, pixels) = read;
  if (pixels == null) return null;
  final rgba = pixels.buffer.asUint8List();
  final text = await offThread(() => _readQr(rgba, width, height));
  return text == null ? null : songFromMessage(text);
}

/// The longest side a picture is read at: a photo has many more pixels than
/// a code needs, and a phone would take seconds over them.
const _longestSide = 1600;

Future<(int, int, ByteData?)> _pixels(Uint8List picture) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(picture);
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (width, height) {
      final smaller = _longestSide / math.max(width, height);
      return smaller >= 1
          ? const ui.TargetImageSize()
          : ui.TargetImageSize(
              width: math.max(1, (width * smaller).round()),
              height: math.max(1, (height * smaller).round()),
            );
    },
  );
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  final pixels = await image.toByteData();
  final size = (image.width, image.height);
  image.dispose();
  return (size.$1, size.$2, pixels);
}

/// The text of the QR code in [rgba], or null. A code hard to read at one
/// size is often clear at another, where the squares fall differently on the
/// pixels: it is tried whole, then smaller.
String? _readQr(Uint8List rgba, int width, int height) {
  final grey = Uint8List(width * height);
  for (var i = 0; i < grey.length; i++) {
    final at = i * 4;
    // Over white, where the picture is transparent.
    grey[i] =
        (rgba[at] * 77 + rgba[at + 1] * 151 + rgba[at + 2] * 28) ~/ 256 +
        255 -
        rgba[at + 3];
  }
  for (final part in const [1.0, 0.7, 0.5, 0.35]) {
    final w = (width * part).round();
    final h = (height * part).round();
    if (math.min(w, h) < 40) break;
    final source = RGBLuminanceSource(
      w,
      h,
      part == 1 ? _opaque(grey) : _opaque(_smaller(grey, width, height, w, h)),
    );
    for (final binarizer in [
      HybridBinarizer(source),
      GlobalHistogramBinarizer(source),
    ]) {
      try {
        return QRCodeReader()
            .decode(
              BinaryBitmap(binarizer),
              hints: DecodeHints()..put(DecodeHintType.tryHarder),
            )
            .text;
      } on Object {
        // No code found this way: the next one.
      }
    }
  }
  return null;
}

Int32List _opaque(Uint8List grey) => Int32List.fromList([
  for (final g in grey) 0xFF000000 | g << 16 | g << 8 | g,
]);

/// [grey] at [w] by [h], each pixel the mean of those it takes the place of.
Uint8List _smaller(Uint8List grey, int width, int height, int w, int h) {
  final out = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    final top = y * height ~/ h;
    final bottom = math.max(top + 1, (y + 1) * height ~/ h);
    for (var x = 0; x < w; x++) {
      final left = x * width ~/ w;
      final right = math.max(left + 1, (x + 1) * width ~/ w);
      var sum = 0;
      for (var row = top; row < bottom; row++) {
        for (var column = left; column < right; column++) {
          sum += grey[row * width + column];
        }
      }
      out[y * w + x] = sum ~/ ((bottom - top) * (right - left));
    }
  }
  return out;
}
