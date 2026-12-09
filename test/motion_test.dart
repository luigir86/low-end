import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/brand.dart';
import 'package:low_end/app/theme.dart';
import 'package:low_end/widgets/cross_fade_paint.dart';
import 'package:low_end/widgets/hub_pulse.dart';
import 'package:material_ui/material_ui.dart';

/// The small movements: the ring left by a touch on a hub, and the ring of
/// Harmony fading to the next chord. Both are still with "remove
/// animations" on, and draw no frames when nothing changes.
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

  Widget hub() => HubPulse(
    child: Builder(
      builder: (context) => GestureDetector(
        key: const Key('hub'),
        behavior: HitTestBehavior.opaque,
        onTap: () => HubPulse.fire(context),
        child: const SizedBox.expand(),
      ),
    ),
  );

  testWidgets('a touch on the hub sends one ring, then nothing moves', (
    tester,
  ) async {
    await tester.pumpWidget(app(hub()));
    expect(tester.hasRunningAnimations, isFalse);
    await tester.tap(find.byKey(const Key('hub')));
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('with "remove animations" on, the touch sends no ring', (
    tester,
  ) async {
    await tester.pumpWidget(app(hub(), still: true));
    await tester.tap(find.byKey(const Key('hub')));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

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
