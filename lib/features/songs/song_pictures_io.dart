import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:flutter/services.dart';

import 'song_pictures.dart';

/// The pictures of the Android app, through SongPictures.kt.
class SystemSongPictures implements SongPictures {
  SystemSongPictures({@visibleForTesting bool? android})
    : _supported = android ?? Platform.isAndroid;

  static const _channel = MethodChannel('low_end/song_pictures');

  final bool _supported;

  @override
  Future<Uint8List?> pick() async {
    if (!_supported) return null;
    try {
      return await _channel.invokeMethod<Uint8List>('pick');
    } on PlatformException catch (error) {
      debugPrint('No picture could be chosen: $error');
      return null;
    }
  }

  @override
  Stream<Uint8List?> get received {
    if (!_supported) return const Stream.empty();
    final out = StreamController<Uint8List?>();
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'open') out.add(call.arguments as Uint8List?);
    });
    unawaited(() async {
      try {
        final waiting = await _channel.invokeListMethod<Uint8List?>('ready');
        (waiting ?? const []).forEach(out.add);
      } on PlatformException catch (error) {
        debugPrint('Pictures from other apps cannot be read: $error');
      }
    }());
    return out.stream;
  }

  @override
  Future<bool> share(
    Uint8List picture, {
    required String name,
    required String text,
  }) async {
    if (!_supported) return false;
    try {
      return await _channel.invokeMethod<bool>('share', {
            'picture': picture,
            'name': name,
            'text': text,
          }) ??
          false;
    } on PlatformException catch (error) {
      debugPrint('The picture of a song could not be shared: $error');
      return false;
    }
  }
}
