import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// The browser's share sheet (Web Share API) with [text]. False where the
/// browser has none or refuses it; true also when the person closes the
/// sheet without choosing (AbortError), which must not copy anything.
Future<bool> shareText(String text) async {
  final data = web.ShareData(text: text);
  final navigator = web.window.navigator;
  if (!navigator.has('share')) return false;
  if (navigator.has('canShare') && !navigator.canShare(data)) return false;
  try {
    await navigator.share(data).toDart;
  } catch (error) {
    return error.toString().contains('AbortError');
  }
  return true;
}
