import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

bool get _android => defaultTargetPlatform == TargetPlatform.android;

const _screen = MethodChannel('low_end/screen');
const _links = MethodChannel('low_end/links');

/// Keeps the screen on, or lets it turn off by itself again
/// (MainActivity's window flag). Nothing outside Android.
Future<void> keepScreenOn(bool on) async {
  if (!_android) return;
  try {
    await _screen.invokeMethod<void>('keepOn', on);
  } on MissingPluginException {
    // No Android side, as in the tests.
  }
}

/// Hands [url] to the phone's browser or to Google Play (MainActivity).
/// False where nothing opens it.
Future<bool> openExternal(String url) async {
  if (!_android) return false;
  try {
    return await _links.invokeMethod<bool>('open', url) ?? false;
  } on MissingPluginException {
    return false;
  }
}

/// Holds the web page's own reload under its service worker while
/// something must not be lost (the first-launch question). Nothing outside
/// the web. Let go, true if the page is going (never here).
bool holdPageReload(bool hold) => false;
