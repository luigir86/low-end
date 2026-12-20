import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/theme.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/audio/track_files.dart';
import 'package:low_end/audio/track_output.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The lowest alpha on the screen: below 255 the phone's wallpaper (or
/// whatever is behind the app) would show through.
Future<int> _lowestAlpha(WidgetTester tester) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  return (await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    image.dispose();
    var lowest = 255;
    for (var i = 3; i < data.lengthInBytes; i += 4 * 7) {
      final alpha = data.getUint8(i);
      if (alpha < lowest) lowest = alpha;
    }
    return lowest;
  }))!;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('opening and closing Settings never shows through the app', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        micInput: FakeMicInput(),
        trackOutput: SilentTrackOutput(),
        trackFiles: FakeTrackFiles(),
      ),
    );
    await tester.pumpAndSettle();

    // Android's page fade: the old and the new page are both half
    // transparent for a moment, over the ground of the app.
    final ground = tester.widget<ColoredBox>(
      find
          .ancestor(
            of: find.byType(Navigator),
            matching: find.byType(ColoredBox),
          )
          .last,
    );
    expect(ground.color, LowEndTheme.dark.colorScheme.surface);

    final lowest = <int>[];
    await tester.tap(find.byIcon(Icons.settings_outlined));
    for (var i = 0; i < 32; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      lowest.add(await _lowestAlpha(tester));
    }
    await tester.pumpAndSettle();
    await tester.pageBack();
    for (var i = 0; i < 32; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      lowest.add(await _lowestAlpha(tester));
    }
    await tester.pumpAndSettle();
    expect(lowest, everyElement(255));
    debugDefaultTargetPlatformOverride = null;
  });

  test('Android page transitions animate the live pages, not pictures', () {
    final builder =
        LowEndTheme.dark.pageTransitionsTheme.builders[TargetPlatform.android]!
            as PredictiveBackPageTransitionsBuilder;
    expect(builder.allowSnapshotting, isFalse);
    // The other platforms keep Material's defaults.
    expect(
      LowEndTheme.dark.pageTransitionsTheme.builders[TargetPlatform.iOS],
      const PageTransitionsTheme().builders[TargetPlatform.iOS],
    );
  });
}
