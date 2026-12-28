import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:web/web.dart' as web;

import 'mic_trouble.dart';
import 'phone_mic.dart';

/// See phone_mic.dart. The list is read without opening a microphone (that
/// alone would wake the headset's): before the microphone is first allowed
/// the names are empty and the browser chooses.
Future<InputDevice?> phoneMic() async {
  try {
    final devices = await web.window.navigator.mediaDevices
        .enumerateDevices()
        .toDart;
    final inputs = [
      for (final device in devices.toDart)
        if (device.kind == 'audioinput')
          InputDevice(id: device.deviceId, label: device.label),
    ];
    final chosen = choosePhoneMic(inputs);
    debugPrint(
      'Microphones: ${inputs.map((i) => i.label).join(', ')}; '
      'chosen: ${chosen?.label ?? 'the browser\'s'}',
    );
    return chosen;
  } catch (error) {
    debugPrint('The microphones could not be listed: $error');
    return null;
  }
}

/// Asks the browser for the microphone: true when it is allowed, false when
/// it is refused, and the browser's own error when the microphone is missing
/// or taken (see [MicTrouble]). The record package answers "no" to all of
/// them.
Future<bool> askBrowserForMicrophone() async {
  final devices = web.window.navigator.mediaDevices;
  try {
    final stream = await devices
        .getUserMedia(web.MediaStreamConstraints(audio: true.toJS))
        .toDart;
    for (final track in stream.getTracks().toDart) {
      track.stop();
    }
    return true;
  } catch (error) {
    if (MicTrouble.of(error) case MicTrouble.missing || MicTrouble.busy) {
      rethrow;
    }
    debugPrint('The microphone was refused: $error');
    return false;
  }
}
