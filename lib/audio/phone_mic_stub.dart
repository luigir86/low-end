import 'package:record/record.dart';

/// See phone_mic.dart: the Android app chooses through the record package.
Future<InputDevice?> phoneMic() async => null;

/// Asks the browser for the microphone; only the web app does.
Future<bool> askBrowserForMicrophone() async => false;
