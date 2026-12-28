import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/app_navigation.dart';
import 'package:low_end/app/low_end_app.dart';
import 'package:low_end/app/settings.dart';
import 'package:low_end/audio/click_output.dart';
import 'package:low_end/audio/mic_input.dart';
import 'package:low_end/audio/tone_output.dart';
import 'package:low_end/widgets/dial.dart';
import 'package:material_ui/material_ui.dart';

/// The empty middle of the four dials, between the hub and the ring, is the
/// same size on every tab (Luigi, 26 December 2026): measured on the pixels,
/// as the eye sees it, from the hub outwards to the first thing drawn.
void main() {
  Future<double> middle(WidgetTester tester, AppSection section) async {
    await tester.pumpWidget(const SizedBox());
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      LowEndApp(
        toneOutput: SilentToneOutput(),
        clickOutput: SilentClickOutput(),
        micInput: FakeMicInput(),
        settings: AppSettings()..rememberSection(section),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final rect = tester.getRect(find.byKey(DialLayout.dialKey).hitTestable());
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    final image = (await tester.runAsync(
      () => layer.toImage(Offset.zero & tester.view.physicalSize),
    ))!;
    final bytes = (await tester.runAsync(
      () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
    ))!;
    final dial = DialGeometry(rect.size);
    int pixel(Offset p) {
      final x = ((rect.left + p.dx) * 2).round();
      final y = ((rect.top + p.dy) * 2).round();
      return bytes.getUint32((y * image.width + x) * 4);
    }

    bool differs(int a, int b) {
      for (var shift = 8; shift < 32; shift += 8) {
        if (((a >> shift) & 0xff) - ((b >> shift) & 0xff) case final d
            when d.abs() > 24) {
          return true;
        }
      }
      return false;
    }

    // The first thing past the hub, over the whole turn.
    var nearest = double.infinity;
    for (var i = 0; i < 360; i++) {
      final angle = i * math.pi / 180;
      final dir = Offset(math.sin(angle), -math.cos(angle));
      final empty = pixel(dial.center + dir * (dial.hub + 2));
      for (var r = dial.hub + 2; r < dial.ringOuter; r += 0.5) {
        if (differs(pixel(dial.center + dir * r), empty)) {
          nearest = math.min(nearest, r);
          break;
        }
      }
    }
    image.dispose();
    return nearest / dial.radius;
  }

  testWidgets('the four dials leave the same middle', (tester) async {
    final edges = {
      for (final s in AppSection.values) s: await middle(tester, s),
    };
    // The ring's inner edge, less its outline and the antialiasing.
    for (final value in edges.values) {
      expect(value, closeTo(0.545, 0.01), reason: '$edges');
    }
    // Within half a pixel of each other.
    final values = edges.values;
    expect(
      values.reduce(math.max) - values.reduce(math.min),
      lessThan(0.004),
      reason: '$edges',
    );
  });
}
