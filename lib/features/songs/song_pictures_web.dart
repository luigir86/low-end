import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:web/web.dart' as web;

import 'song_pictures.dart';

/// The pictures of the web app, through the browser.
class SystemSongPictures implements SongPictures {
  Completer<Uint8List?>? _pending;

  /// Not `async`, and nothing awaited before the click, as for the Player's
  /// files (system_track_files_web.dart). On the iPhone it offers the photo
  /// library, the camera and the files.
  @override
  Future<Uint8List?> pick() {
    // A chooser left open and forgotten gives way to this one.
    if (_pending case final left? when !left.isCompleted) left.complete(null);
    final done = _pending = Completer<Uint8List?>();
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = 'image/*';
    input.style.cssText =
        'position:fixed;left:-1000px;top:0;width:1px;height:1px;opacity:0';
    web.document.body?.append(input);
    // A tear-off of an interop member does not compile for the web.
    // ignore: unnecessary_lambdas
    done.future.whenComplete(() => input.remove()).ignore();
    void finish(Uint8List? picture) {
      if (!done.isCompleted) done.complete(picture);
    }

    var changed = false;
    input.onchange = ((web.Event _) {
      changed = true;
      unawaited(_read(input.files?.item(0)).then(finish));
    }).toJS;
    // A picture still in iCloud may come a moment after a "cancel".
    input.addEventListener(
      'cancel',
      ((web.Event _) {
        Timer(const Duration(seconds: 2), () {
          if (!changed) finish(null);
        });
      }).toJS,
    );
    input.click();
    return done.future;
  }

  /// The bytes of [file]; none, which is no picture, if they cannot be read.
  static Future<Uint8List?> _read(web.File? file) async {
    if (file == null) return null;
    try {
      return (await file.arrayBuffer().toDart).toDart.asUint8List();
    } on Object catch (error) {
      debugPrint('A picture could not be read: $error');
      return Uint8List(0);
    }
  }

  /// A web page is not offered to other apps.
  @override
  Stream<Uint8List?> get received => const Stream.empty();

  @override
  Future<bool> share(
    Uint8List picture, {
    required String name,
    required String text,
  }) async {
    final navigator = web.window.navigator;
    final data = web.ShareData(
      files: [
        web.File(
          [picture.toJS].toJS,
          '$name.png',
          web.FilePropertyBag(type: 'image/png'),
        ),
      ].toJS,
      text: text,
    );
    if (!navigator.has('canShare') || !navigator.canShare(data)) return false;
    try {
      await navigator.share(data).toDart;
    } catch (error) {
      // Closed without choosing: nothing to send another way.
      return error.toString().contains('AbortError');
    }
    return true;
  }
}
