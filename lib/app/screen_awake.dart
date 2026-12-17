import 'package:flutter/foundation.dart';

import 'system_io.dart'
    if (dart.library.js_interop) 'system_web.dart'
    as system;

/// Keeps the screen on while something plays or the tuner listens: with the
/// phone on the music stand, the ring of beats and the strobe must not go
/// dark after the phone's timeout, with both hands on the bass.
///
/// Kept behind an interface so the rest of the app can be tested without a
/// phone.
abstract class ScreenAwake {
  /// Keeps the screen on, or lets it turn off by itself again.
  Future<void> keepOn(bool on);
}

/// [ScreenAwake] backed by the window's flag on Android
/// (android/.../ScreenOn.kt) and the page's wake lock on the web.
class SystemScreenAwake implements ScreenAwake {
  bool? _on;

  @override
  Future<void> keepOn(bool on) async {
    if (on == _on) return;
    _on = on;
    try {
      await system.keepScreenOn(on);
    } catch (error) {
      debugPrint('Screen could not be kept on: $error');
    }
  }
}

/// [ScreenAwake] that remembers what it was asked; used in tests.
@visibleForTesting
class FakeScreenAwake implements ScreenAwake {
  var on = false;

  @override
  Future<void> keepOn(bool on) async => this.on = on;
}
