import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

bool _wanted = false;
web.WakeLockSentinel? _lock;
bool _listening = false;

/// Keeps the screen on with the page's wake lock (Safari 16.4 and later),
/// or lets it go. The browser drops the lock when the page is hidden: it is
/// asked again when the page comes back, if still wanted.
Future<void> keepScreenOn(bool on) async {
  _wanted = on;
  if (!_listening) {
    _listening = true;
    web.document.addEventListener(
      'visibilitychange',
      ((web.Event _) {
        if (_wanted && web.document.visibilityState == 'visible') {
          unawaited(_request().catchError((Object _) {}));
        }
      }).toJS,
    );
  }
  if (on) {
    await _request();
  } else {
    final lock = _lock;
    _lock = null;
    if (lock != null && !lock.released) await lock.release().toDart;
  }
}

Future<void> _request() async {
  final lock = _lock;
  if (lock != null && !lock.released) return;
  final navigator = web.window.navigator;
  if (!navigator.has('wakeLock')) return;
  final sentinel = await navigator.wakeLock.request('screen').toDart;
  final held = _lock;
  if (_wanted && (held == null || held.released)) {
    _lock = sentinel;
  } else {
    // Let go while the request was on its way, or another request (on,
    // off and on again quickly) already got one: a second lock kept here
    // would never be released, and the screen would stay on after a stop.
    await sentinel.release().toDart;
  }
}

/// Opens [url] in a new tab.
Future<bool> openExternal(String url) async {
  web.window.open(url, '_blank', 'noopener');
  return true;
}

@JS('lowEndHoldReload')
external set _holdReload(bool value);

@JS('lowEndReleaseReload')
external JSFunction? get _releaseReload;

/// Holds the page's reload under its service worker
/// (web/flutter_bootstrap.js) while something must not be lost, such as
/// the first-launch question: it would close with the page and never come
/// back. Let go, a reload that came meanwhile happens then: true if the
/// page is going.
bool holdPageReload(bool hold) {
  _holdReload = hold;
  if (hold) return false;
  final going = _releaseReload?.callAsFunction();
  return going.isA<JSBoolean>() && (going as JSBoolean).toDart;
}
