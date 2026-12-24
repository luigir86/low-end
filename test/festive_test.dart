import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/brand.dart';
import 'package:low_end/app/festive.dart';
import 'package:low_end/app/startup_reveal.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Easter Sunday matches the calendar', () {
    for (final (year, month, day) in [
      (2026, 4, 5),
      (2027, 3, 28),
      (2028, 4, 16),
      (2029, 4, 1),
      (2038, 4, 25),
      (2285, 3, 22),
    ]) {
      expect(easterSunday(year), DateTime.utc(year, month, day));
    }
  });

  test('each holiday has its days, and no more', () {
    // The same table as FestiveSplashTest.kt and web/index.html.
    for (final (date, festivity) in [
      (DateTime(2026, 12, 23, 23, 59), null),
      (DateTime(2026, 12, 24), Festivity.christmas),
      (DateTime(2026, 12, 26, 23, 59), Festivity.christmas),
      (DateTime(2026, 12, 29, 23, 59), Festivity.christmas),
      (DateTime(2026, 12, 30), null),
      (DateTime(2026, 12, 31), Festivity.newYear),
      (DateTime(2027, 1, 1, 23, 59), Festivity.newYear),
      (DateTime(2027, 1, 2), null),
      (DateTime(2027, 2, 6), null),
      // Shrove Tuesday 2027 is 9 February: Sunday to Tuesday.
      (DateTime(2027, 2, 7), Festivity.carnival),
      (DateTime(2027, 2, 9), Festivity.carnival),
      (DateTime(2027, 2, 10), null),
      (DateTime(2027, 2, 13), Festivity.valentine),
      (DateTime(2027, 2, 14), Festivity.valentine),
      (DateTime(2027, 2, 15), null),
      // Shrove Tuesday 2029 is 13 February: the mask keeps the 13th and
      // the heart the 14th.
      (DateTime(2029, 2, 11), Festivity.carnival),
      (DateTime(2029, 2, 13), Festivity.carnival),
      (DateTime(2029, 2, 14), Festivity.valentine),
      (DateTime(2027, 3, 28), Festivity.easter),
      (DateTime(2027, 3, 29), Festivity.easter),
      (DateTime(2027, 3, 30), null),
      // No April fool: 1 April is Easter only when Easter falls on it.
      (DateTime(2027, 4, 1), null),
      (DateTime(2029, 4, 1), Festivity.easter),
      (DateTime(2027, 10, 29), null),
      (DateTime(2027, 10, 30), Festivity.halloween),
      (DateTime(2027, 10, 31), Festivity.halloween),
      (DateTime(2027, 11, 1), null),
      (DateTime(2027, 7, 15), null),
    ]) {
      expect(festivityOn(date), festivity, reason: '$date');
    }
  });

  test('both New Year days show the coming year', () {
    expect(newYearOf(DateTime(2026, 12, 31)), 2027);
    expect(newYearOf(DateTime(2027, 1, 1)), 2027);
  });

  Finder detail(Festivity festivity) => find.byWidgetPredicate(
    (w) =>
        w is CustomPaint &&
        w.foregroundPainter is FestivePainter &&
        (w.foregroundPainter! as FestivePainter).festivity == festivity,
  );

  for (final (date, festivity) in [
    (DateTime(2026, 12, 24), Festivity.christmas),
    (DateTime(2026, 12, 31), Festivity.newYear),
    (DateTime(2027, 2, 8), Festivity.carnival),
    (DateTime(2027, 2, 14), Festivity.valentine),
    (DateTime(2027, 3, 29), Festivity.easter),
    (DateTime(2027, 10, 31), Festivity.halloween),
    (DateTime(2026, 12, 1), null),
  ]) {
    testWidgets('the startup lion on $date: $festivity', (tester) async {
      await tester.pumpWidget(
        StartupReveal(now: date, child: const SizedBox()),
      );
      expect(find.byType(Image), findsOneWidget);
      if (festivity == null) {
        expect(
          find.byWidgetPredicate(
            (w) => w is CustomPaint && w.foregroundPainter is FestivePainter,
          ),
          findsNothing,
        );
      } else {
        expect(detail(festivity), findsOneWidget);
      }
      await tester.pump(LowEndBrand.transition);
      await tester.pump();
    });
  }

  test('every detail paints at any size without errors', () {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    for (final festivity in Festivity.values) {
      for (final fill in [.5, .8]) {
        FestivePainter(
          festivity,
          fill: fill,
          year: 2027,
        ).paint(canvas, const Size(80, 80));
      }
    }
    recorder.endRecording().dispose();
    expect(
      const FestivePainter(Festivity.easter)
          .shouldRepaint(const FestivePainter(Festivity.easter)),
      isFalse,
    );
    expect(
      const FestivePainter(Festivity.easter)
          .shouldRepaint(const FestivePainter(Festivity.halloween)),
      isTrue,
    );
  });
}
