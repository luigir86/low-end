import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/brand.dart';
import 'package:low_end/app/festive.dart';
import 'package:low_end/app/startup_reveal.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('the hat is worn from 20 December to 6 January inclusive', () {
    // The same table as ChristmasSplashTest.kt and web/index.html.
    for (final (date, hat) in [
      (DateTime(2026, 12, 19, 23, 59), false),
      (DateTime(2026, 12, 20), true),
      (DateTime(2026, 12, 31), true),
      (DateTime(2027, 1, 1), true),
      (DateTime(2027, 1, 6, 23, 59), true),
      (DateTime(2027, 1, 7), false),
      (DateTime(2027, 7, 15), false),
    ]) {
      expect(isChristmasTime(date), hat, reason: '$date');
    }
  });

  Finder hat() => find.byWidgetPredicate(
    (w) => w is CustomPaint && w.foregroundPainter is SantaHatPainter,
  );

  for (final (date, worn) in [
    (DateTime(2026, 12, 24), true),
    (DateTime(2026, 12, 1), false),
  ]) {
    testWidgets('the startup lion wears the hat: $worn on $date', (
      tester,
    ) async {
      await tester.pumpWidget(
        StartupReveal(now: date, child: const SizedBox()),
      );
      expect(find.byType(Image), findsOneWidget);
      expect(hat(), worn ? findsOneWidget : findsNothing);
      await tester.pump(LowEndBrand.transition);
      await tester.pump();
    });
  }

  test('the hat paints at any size without errors', () {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    for (final fill in [.5, .8]) {
      SantaHatPainter(fill: fill).paint(canvas, const Size(80, 80));
    }
    recorder.endRecording().dispose();
    expect(
      const SantaHatPainter().shouldRepaint(const SantaHatPainter()),
      isFalse,
    );
  });
}
