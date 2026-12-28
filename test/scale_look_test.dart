import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/widgets/scale_look.dart';

/// The tempo and cents scales fade towards their ends; their numbers fade
/// only as they come in or go, so that a number that can be read keeps the
/// contrast of text (WCAG 1.4.3).
void main() {
  const width = 360.0;

  test('the ticks fade over the last fifth of each half', () {
    expect(ScaleLook.shown(width / 2, width), 1);
    expect(ScaleLook.shown(width * 0.1, width), closeTo(0.5, 1e-9));
    expect(ScaleLook.shown(0, width), 0);
  });

  test('a number is whole until its last few pixels', () {
    // The tuner's ±50, a twelfth of the width from each end, and a tempo
    // number a tenth from the end.
    for (final x in [width / 12, width * 11 / 12, width * 0.1, width * 0.9]) {
      expect(ScaleLook.shownNumber(x, width), 1, reason: 'at $x');
    }
    expect(ScaleLook.shownNumber(width * 0.03, width), closeTo(0.5, 1e-9));
    expect(ScaleLook.shownNumber(0, width), 0);
  });
}
