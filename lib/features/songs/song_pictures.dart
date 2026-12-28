import 'dart:async';
import 'dart:typed_data';

import 'song_pictures_io.dart'
    if (dart.library.js_interop) 'song_pictures_web.dart'
    as platform;

/// The system's side of a song's QR code: sending it as a picture, choosing
/// a picture that has one, and those shared from another app. Kept behind an
/// interface so that the rest can be tested without a phone.
abstract interface class SongPictures {
  /// Those of the phone, or of the browser.
  factory SongPictures.system() = platform.SystemSongPictures;

  /// The phone's own window to choose one picture, with no permission; null
  /// if closed without a choice. In a web page it must be called inside the
  /// touch, with nothing awaited before it (Safari refuses it otherwise).
  Future<Uint8List?> pick();

  /// The pictures shared from another app to Low End (Android), those that
  /// came before anyone listened first; null for one that could not be
  /// opened.
  Stream<Uint8List?> get received;

  /// Opens the share sheet with [picture], a PNG that takes the name [name],
  /// and [text] beside it. False where pictures cannot be shared.
  Future<bool> share(
    Uint8List picture, {
    required String name,
    required String text,
  });
}

/// A [SongPictures] for tests: [next] is what is chosen.
class FakeSongPictures implements SongPictures {
  FakeSongPictures({this.next, this.shares = true});

  Uint8List? next;

  /// Whether pictures can be shared, and those that were.
  bool shares;
  final shared = <({Uint8List picture, String name, String text})>[];

  final incoming = StreamController<Uint8List?>();

  @override
  Future<Uint8List?> pick() async => next;

  @override
  Stream<Uint8List?> get received => incoming.stream;

  @override
  Future<bool> share(
    Uint8List picture, {
    required String name,
    required String text,
  }) async {
    if (shares) shared.add((picture: picture, name: name, text: text));
    return shares;
  }
}
