import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/brand.dart';
import 'package:low_end/app/theme.dart';
import 'package:low_end/widgets/cross_fade_paint.dart';
import 'package:material_ui/material_ui.dart';

/// The ring of Harmony fading to the next chord: still with "remove
/// animations" on, and no frames when nothing changes. (The ring a touch on
/// a hub sent outwards was taken out again on 9 December 2026, after a try
/// on the phone: too evident, it confused.)
void main() {
  Widget app(Widget child, {bool still = false}) => Theme(
    data: LowEndTheme.forPalette(LowEndBrand.palette),
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: SizedBox.square(dimension: 200, child: child)),
      ),
    ),
  );

  testWidgets('a new picture fades in once, an unchanged one does not', (
    tester,
  ) async {
    await tester.pumpWidget(app(const CrossFadePaint(painter: _Dot(1))));
    await tester.pumpWidget(app(const CrossFadePaint(painter: _Dot(1))));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(app(const CrossFadePaint(painter: _Dot(2))));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('with "remove animations" on, the picture changes at once', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(const CrossFadePaint(painter: _Dot(1)), still: true),
    );
    await tester.pumpWidget(
      app(const CrossFadePaint(painter: _Dot(2)), still: true),
    );
    expect(tester.hasRunningAnimations, isFalse);
  });
}

class _Dot extends CustomPainter {
  const _Dot(this.id);

  final int id;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawCircle(Offset(id * 10.0, 10), 5, Paint());

  @override
  bool shouldRepaint(_Dot old) => old.id != id;
}
