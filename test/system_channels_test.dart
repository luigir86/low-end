import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/about.dart';
import 'package:low_end/app/screen_awake.dart';

// The screen kept on and the links opened go to the app's own Android code
// (ScreenOn.kt, OpenLinks.kt), with no package in between.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    for (final name in ['low_end/screen', 'low_end/links']) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (call) async {
        calls.add(call);
        return call.method == 'open' ? true : null;
      });
    }
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    for (final name in ['low_end/screen', 'low_end/links']) {
      messenger.setMockMethodCallHandler(MethodChannel(name), null);
    }
  });

  test('the screen is kept on and let go, once per change', () async {
    final screen = SystemScreenAwake();
    await screen.keepOn(true);
    await screen.keepOn(true);
    await screen.keepOn(false);
    expect(calls.map((c) => '${c.method} ${c.arguments}'), [
      'keepOn true',
      'keepOn false',
    ]);
  });

  test('a link goes to Android as it is', () async {
    await openLink(playStoreUrl);
    expect(calls.single.method, 'open');
    expect(calls.single.arguments, playStoreUrl);
  });

  test('without the Android side nothing breaks', () async {
    for (final name in ['low_end/screen', 'low_end/links']) {
      messenger.setMockMethodCallHandler(MethodChannel(name), null);
    }
    await SystemScreenAwake().keepOn(true);
    await openLink(orchestraUrl);
  });

  test('outside Android nothing is called', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await SystemScreenAwake().keepOn(true);
    await openLink(sourceCodeUrl);
    expect(calls, isEmpty);
  });
}
