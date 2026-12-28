import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import '../features/player/track_tags.dart';
import 'mp3_length_frame.dart';
import 'recorded_track.dart';
import 'track_files.dart';
import 'track_output.dart';
import 'web_peaks_limits.dart';

@JS('lowEndPeaks')
external JSFunction? get _peaksFunction;

@JS('lowEndNote')
external JSFunction? get _noteFunction;

/// A line in the on-screen diagnosis (?diagnosi=1, web/flutter_bootstrap.js),
/// when it is on.
void _note(String text) => _noteFunction?.callAsFunction(null, text.toJS);

/// See system_track_files.dart.
TrackFiles systemTrackFiles() => WebTrackFiles();

final _takes = <String, web.File>{};
Future<String> recordingPath(String name) async => name;

Future<RecordedTrack> recordedTrack(String url, String name) async {
  try {
    final response = await web.window.fetch(url.toJS).toDart;
    final blob = await response.blob().toDart;
    _takes[url] = web.File(
      [blob].toJS,
      name,
      web.FilePropertyBag(type: 'audio/wav'),
    );
    return RecordedTrack(uri: url, name: name);
  } catch (_) {
    web.URL.revokeObjectURL(url);
    rethrow;
  }
}

Future<bool> saveRecording(RecordedTrack track) async {
  final link = web.HTMLAnchorElement()
    ..href = track.uri
    ..download = track.exportName;
  link.click();
  return true;
}

/// Shares the take as a copy named [RecordedTrack.exportName], as audio.
/// A plain-file (document) type, which would make WhatsApp keep the name,
/// was refused by the phone's browser on 11/11: "Audio operation failed".
Future<bool> shareRecording(RecordedTrack track) async {
  final take = _takes[track.uri]!;
  final data = web.ShareData(
    files: [
      web.File(
        [take].toJS,
        track.exportName,
        web.FilePropertyBag(type: take.type),
      ),
    ].toJS,
    title: track.baseName,
  );
  final navigator = web.window.navigator;
  if (!navigator.has('canShare') || !navigator.canShare(data)) return false;
  try {
    await navigator.share(data).toDart;
  } catch (error) {
    if (error.toString().contains('AbortError')) return true;
    rethrow;
  }
  return true;
}

/// A web page is not offered to other apps as a player.
Stream<TrackRef> receivedTracks({bool? android}) => const Stream.empty();

/// [TrackFiles] from the browser's file chooser. The file becomes a `blob:`
/// address the audio element plays; it lasts as long as the page.
class WebTrackFiles implements TrackFiles {
  Completer<TrackRef?>? _pending;

  /// The files chosen, by their blob address: the wave is read from them.
  final _files = <String, web.File>{};

  /// The audio formats offered, by their extensions only; the browser may
  /// still list others. Not "audio/*": Safari on the iPhone reads it as
  /// video (WebKit's WKFileUploadPanel.mm: there is no audio-only camera),
  /// and its menu then offered the photo library and the video camera
  /// before the files. The iPhone's own recordings (Voice Memos) are .m4a.
  static const _accept = '.mp3,.m4a,.aac,.wav,.flac,.aif,.aiff,.caf';

  /// Not `async`, and nothing awaited before the click: Safari opens the
  /// chooser only inside the touch that asked for it.
  @override
  Future<TrackRef?> pick() {
    // A chooser left open and forgotten (some browsers never say it was
    // closed) gives way to this one.
    _pending?.complete(null);
    final done = Completer<TrackRef?>();
    _pending = done;
    final input = web.HTMLInputElement()
      ..type = 'file'
      ..accept = _accept;
    // In the page until the choice: Safari on the iPhone may otherwise let
    // go of a chooser that nothing holds, and never say what was chosen.
    input.style.cssText =
        'position:fixed;left:-1000px;top:0;width:1px;height:1px;opacity:0';
    web.document.body?.append(input);
    // A tear-off of an interop member does not compile for the web.
    // ignore: unnecessary_lambdas
    done.future.whenComplete(() => input.remove()).ignore();
    var changed = false;
    input.onchange = ((web.Event _) {
      changed = true;
      final file = input.files?.item(0);
      _note(
        file == null
            ? 'chooser: no file'
            : 'chooser: ${file.size} bytes, "${file.type}"',
      );
      if (file == null) {
        _finish(done, null);
        return;
      }
      unawaited(
        _playable(file).then((blob) {
          final uri = web.URL.createObjectURL(blob);
          _files[uri] = file;
          _note('chooser: track ready, ${blob.size} bytes');
          _finish(done, TrackRef(uri: uri, name: file.name, size: file.size));
        }),
      );
    }).toJS;
    // A file still in iCloud is fetched after the chooser closes: a cancel
    // followed by the file is waited for a moment.
    input.addEventListener(
      'cancel',
      ((web.Event _) {
        _note('chooser: cancel');
        Timer(const Duration(seconds: 2), () {
          if (!changed) _finish(done, null);
        });
      }).toJS,
    );
    _note('chooser: open');
    input.click();
    return done.future;
  }

  /// What the audio element is given: the file itself, or, for an MP3 with
  /// no frame that tells its length, the file with one (mp3_length_frame.dart):
  /// Safari on the iPhone would never tell the length of it. A longer MP3
  /// than [_lengthFrameMaxBytes] is given as it is: it is read whole here.
  static Future<web.Blob> _playable(web.File file) async {
    final mp3 =
        file.type == 'audio/mpeg' || file.name.toLowerCase().endsWith('.mp3');
    if (!mp3 || file.size > _lengthFrameMaxBytes) return file;
    try {
      // A file that cannot be read in time is given as it is.
      final data = await file.arrayBuffer().toDart.timeout(
        const Duration(seconds: 10),
      );
      final made = mp3LengthFrame(data.toDart.asUint8List());
      if (made == null) return file;
      return web.Blob(
        [made.frame.toJS, file.slice(made.audioStart)].toJS,
        web.BlobPropertyBag(type: 'audio/mpeg'),
      );
    } on Object catch (error) {
      debugPrint('The length of an MP3 could not be added: $error');
      _note('chooser: MP3 not read: $error');
      return file;
    }
  }

  /// About two hours at 160 kbit/s.
  static const _lengthFrameMaxBytes = 150 * 1000 * 1000;

  void _finish(Completer<TrackRef?> done, TrackRef? track) {
    if (!done.isCompleted) done.complete(track);
    if (identical(_pending, done)) _pending = null;
  }

  // A blob does not survive the page, so nothing is remembered here.
  @override
  Future<bool> canRead(TrackRef track) async => false;

  /// The ID3v2 tag at the start of an MP3 (the browser tells no more): the
  /// first 128 KB of the file are read.
  @override
  Future<TrackTags> tags(TrackRef track) async {
    const none = (title: null, artist: null);
    final file = _files[track.uri];
    if (file == null) return none;
    try {
      final head = await file.slice(0, 128 * 1024).arrayBuffer().toDart;
      return readId3Tags(head.toDart.asUint8List());
    } on Object catch (error) {
      debugPrint('The tags of a track could not be read: $error');
      return none;
    }
  }

  /// The browser decodes the whole file (web/flutter_bootstrap.js), so only
  /// a file within the limits of web_peaks_limits.dart is tried, and the
  /// peaks come in one piece. An error means no wave, never a message.
  @override
  Stream<Uint16List> peaks(
    TrackRef track, {
    required Duration duration,
    void Function(Uint16List sketch)? onSketch,
  }) async* {
    final file = _files[track.uri] ?? _takes[track.uri];
    final read = _peaksFunction;
    if (file == null ||
        read == null ||
        !webPeaksAllowed(size: file.size, duration: duration)) {
      throw StateError('no wave for this track');
    }
    try {
      final data = await file.arrayBuffer().toDart;
      final promise = read.callAsFunction(null, data) as JSPromise;
      final peaks = (await promise.toDart) as JSUint16Array;
      yield peaks.toDart;
    } catch (error) {
      debugPrint('The browser could not read the wave of a track: $error');
      rethrow;
    }
  }

  @override
  Future<void> release(TrackRef track) async {
    _files.remove(track.uri);
    _takes.remove(track.uri);
    web.URL.revokeObjectURL(track.uri);
  }
}
