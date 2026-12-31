import 'package:flutter/foundation.dart';

import 'install_app_io.dart'
    if (dart.library.js_interop) 'install_app_web.dart'
    as where;

/// How the web app can be put on the Home Screen, the desktop or the Dock
/// from where it runs now ("Install the app", 10 December 2026).
enum InstallWay {
  /// Nothing to offer: the Android app, the web app already installed, or a
  /// browser that cannot install it (Firefox on a computer).
  none,

  /// The browser's own install window, opened by the button (Chrome, Edge,
  /// Samsung Internet, on phones and computers).
  browser,

  /// iPhone and iPad: no page can install itself; a short guide says
  /// Share › Add to Home Screen.
  homeScreen,

  /// Safari on a Mac: a short guide says File › Add to Dock.
  dock,

  /// Firefox on Android: a short guide says menu › Install.
  browserMenu,
}

/// Whether the browser may delete what the app keeps by itself: in a tab of
/// Safari (every browser on the iPhone), after seven days of use without
/// opening the page. The app on the Home Screen or in the Dock keeps it.
bool safariMayForget(AppInstall install) => switch (install.way) {
  InstallWay.homeScreen || InstallWay.dock => true,
  _ => false,
};

/// Where the app runs, as the browser tells it.
abstract class InstallPlatform {
  /// The way to install from here, now.
  InstallWay get way;

  /// A phone or a tablet, not a computer: the button shows a phone with an
  /// arrow, or a screen with an arrow.
  bool get onPhone;

  /// Opens the browser's install window; true when the person installed.
  Future<bool> openBrowserWindow();

  /// Calls [changed] when [way] may have changed (the browser's install
  /// window became available, or the app was installed).
  void listen(VoidCallback changed);
}

/// Nothing to install: the Android app, and the tests by default.
class NoInstall implements InstallPlatform {
  const NoInstall();

  @override
  InstallWay get way => InstallWay.none;

  @override
  bool get onPhone => true;

  @override
  Future<bool> openBrowserWindow() async => false;

  @override
  void listen(VoidCallback changed) {}
}

/// The "Install the app" button and the action `install_app`: shown only
/// while the web app runs in a browser tab that can install it.
class AppInstall extends ChangeNotifier {
  AppInstall({InstallPlatform? platform})
    : _platform = platform ?? _defaultPlatform() {
    _platform.listen(notifyListeners);
  }

  final InstallPlatform _platform;

  static InstallPlatform _defaultPlatform() => where.installPlatform();

  InstallWay get way => _platform.way;

  bool get offered => way != InstallWay.none;

  bool get onPhone => _platform.onPhone;

  /// Opens the browser's install window; true when the person installed.
  Future<bool> openBrowserWindow() async {
    final installed = await _platform.openBrowserWindow();
    notifyListeners();
    return installed;
  }
}
