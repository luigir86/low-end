import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'install_app.dart';

/// The web app in a browser: what web/index.html kept of the browser's
/// install event, and what the browser says of itself.
InstallPlatform installPlatform() => _WebInstall();

class _WebInstall implements InstallPlatform {
  JSObject? get _kept {
    final kept = web.window.getProperty<JSObject?>('lowEndInstall'.toJS);
    return kept;
  }

  JSObject? get _event => _kept?.getProperty<JSObject?>('event'.toJS);

  bool get _installedNow =>
      _kept?.getProperty<JSBoolean?>('installed'.toJS)?.toDart ?? false;

  String get _agent => web.window.navigator.userAgent;

  int get _touchPoints => web.window.navigator.maxTouchPoints;

  /// Opened from the Home Screen, the desktop or the Dock, not in a tab.
  bool get _standalone {
    for (final mode in [
      'standalone',
      'fullscreen',
      'minimal-ui',
      'window-controls-overlay',
    ]) {
      if (web.window.matchMedia('(display-mode: $mode)').matches) return true;
    }
    final navigator = web.window.navigator as JSObject;
    return navigator.getProperty<JSBoolean?>('standalone'.toJS)?.toDart ??
        false;
  }

  /// iPhone, iPad (which says "Macintosh" but has touch) and iPod.
  bool get _apple =>
      RegExp('iPhone|iPad|iPod').hasMatch(_agent) ||
      (_agent.contains('Macintosh') && _touchPoints > 1);

  bool get _android => _agent.contains('Android');

  @override
  bool get onPhone => _apple || _android || _agent.contains('Mobile');

  @override
  InstallWay get way {
    if (_installedNow || _standalone) return InstallWay.none;
    if (_event != null) return InstallWay.browser;
    if (_apple) return InstallWay.homeScreen;
    final firefox = _agent.contains('Firefox');
    if (_android && firefox) return InstallWay.browserMenu;
    // Safari on a Mac (from Sonoma): not Chrome, Edge or Firefox, which say
    // "Safari" too.
    final safari =
        _agent.contains('Macintosh') &&
        _agent.contains('Safari') &&
        !RegExp('Chrome|Chromium|CriOS|Edg|Firefox|FxiOS|OPR').hasMatch(_agent);
    if (safari) return InstallWay.dock;
    return InstallWay.none;
  }

  @override
  Future<bool> openBrowserWindow() async {
    final event = _event;
    if (event == null) return false;
    try {
      await event.callMethod<JSPromise<JSAny?>>('prompt'.toJS).toDart;
      final choice = await event
          .getProperty<JSPromise<JSObject>>('userChoice'.toJS)
          .toDart;
      final accepted =
          choice.getProperty<JSString?>('outcome'.toJS)?.toDart == 'accepted';
      // The event serves once: the browser sends a new one if it can still
      // install.
      _kept?.setProperty('event'.toJS, null);
      if (accepted) _kept?.setProperty('installed'.toJS, true.toJS);
      return accepted;
    } catch (error) {
      debugPrint('Install window: $error');
      return false;
    }
  }

  @override
  void listen(VoidCallback changed) {
    web.window.addEventListener(
      'lowendinstallchange',
      ((web.Event _) => changed()).toJS,
    );
  }
}
