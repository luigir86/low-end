import 'dart:math' as math;
import 'dart:typed_data';

import 'audio_format.dart';
import 'in_steps.dart';

// The WAV files the app writes for the engine: the click, the tone, the
// piano and the fork's A, all at [audioSampleRate], 16 bits.

/// Wraps mono samples from -1 to 1 into a 16-bit PCM WAV file.
Uint8List monoWav(Float64List samples) {
  final data = samples.length * 2;
  final bytes = ByteData(44 + data);
  void ascii(int at, String text) {
    for (var i = 0; i < text.length; i++) {
      bytes.setUint8(at + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  bytes.setUint32(4, 36 + data, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little); // Size of this chunk.
  bytes.setUint16(20, 1, Endian.little); // PCM.
  bytes.setUint16(22, 1, Endian.little); // Mono.
  bytes.setUint32(24, audioSampleRate, Endian.little);
  bytes.setUint32(28, audioSampleRate * 2, Endian.little); // Bytes per second.
  bytes.setUint16(32, 2, Endian.little); // Bytes per sample.
  bytes.setUint16(34, 16, Endian.little); // Bits per sample.
  ascii(36, 'data');
  bytes.setUint32(40, data, Endian.little);
  // Every phone is little-endian, as WAV is: the samples go straight into
  // the file, without a call per byte (a slow bar has 350 000 of them).
  final pcm = Endian.host == Endian.little
      ? bytes.buffer.asInt16List(44, samples.length)
      : null;
  for (var i = 0; i < samples.length; i++) {
    var v = samples[i];
    if (v > 1) {
      v = 1;
    } else if (v < -1) {
      v = -1;
    }
    final s = (v * 32767).round();
    if (pcm != null) {
      pcm[i] = s;
    } else {
      bytes.setInt16(44 + i * 2, s, Endian.little);
    }
  }
  return bytes.buffer.asUint8List();
}

/// Wraps two channels from -1 to 1 into a 16-bit stereo PCM WAV file,
/// with a touch of triangular dither, so the quiet ends of the notes and
/// the room fade into noise rather than into steps.
Uint8List stereoWav(Float32List left, Float32List right) {
  final out = StepResult<Uint8List>();
  runSteps(stereoWavSteps(left, right, out));
  return out.value;
}

/// [stereoWav] cut into small steps (see runInSlices).
Iterable<void> stereoWavSteps(
  Float32List left,
  Float32List right,
  StepResult<Uint8List> out,
) sync* {
  final frames = left.length;
  final data = frames * 4;
  final bytes = ByteData(44 + data);
  void ascii(int at, String text) {
    for (var i = 0; i < text.length; i++) {
      bytes.setUint8(at + i, text.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  bytes.setUint32(4, 36 + data, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little); // PCM.
  bytes.setUint16(22, 2, Endian.little); // Stereo.
  bytes.setUint32(24, audioSampleRate, Endian.little);
  bytes.setUint32(28, audioSampleRate * 4, Endian.little);
  bytes.setUint16(32, 4, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  bytes.setUint32(40, data, Endian.little);
  final pcm = Endian.host == Endian.little
      ? bytes.buffer.asInt16List(44, frames * 2)
      : null;
  final random = math.Random(5);
  for (var from = 0; from < frames * 2; from += 32768) {
    _toPcm(
      left,
      right,
      bytes,
      pcm,
      random,
      from,
      math.min(frames * 2, from + 32768),
    );
    yield null;
  }
  out.value = bytes.buffer.asUint8List();
}

/// Samples [from] to [to] (not included) of [stereoWav], the channels
/// taken in turn.
void _toPcm(
  Float32List left,
  Float32List right,
  ByteData bytes,
  Int16List? pcm,
  math.Random random,
  int from,
  int to,
) {
  for (var i = from; i < to; i++) {
    final v = (i.isEven ? left : right)[i >> 1];
    final dither = random.nextDouble() - random.nextDouble();
    // Not clamp(), which in a browser costs more than the rest.
    var s = (v * 32767 + dither).round();
    if (s > 32767) {
      s = 32767;
    } else if (s < -32768) {
      s = -32768;
    }
    if (pcm != null) {
      pcm[i] = s;
    } else {
      bytes.setInt16(44 + i * 2, s, Endian.little);
    }
  }
}
