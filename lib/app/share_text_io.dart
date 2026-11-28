import 'package:flutter/services.dart';

const _channel = MethodChannel('low_end/share');

/// Android's share sheet with [text] (MainActivity). False where there is
/// none, as in the tests.
Future<bool> shareText(String text) async {
  try {
    return await _channel.invokeMethod<bool>('text', text) ?? false;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}
