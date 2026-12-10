import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/widgets/dial.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final dial = DialGeometry(const Size(400, 400));
  Offset at(double r, double a) =>
      dial.center + Offset(math.cos(a), math.sin(a)) * r;

  test('every dial segment has rounded corners', () {
    const a0 = 0.3, sweep = 0.45;
    final path = dial.roundedSegment(a0, sweep, dial.ringInner, dial.ringOuter);
    final middle = (dial.ringInner + dial.ringOuter) / 2;
    expect(path.contains(at(middle, a0 + sweep / 2)), isTrue);
    // The sharp corners are cut off...
    for (final r in [dial.ringInner + 0.5, dial.ringOuter - 0.5]) {
      expect(path.contains(at(r, a0 + 0.002)), isFalse);
      expect(path.contains(at(r, a0 + sweep - 0.002)), isFalse);
    }
    // ...but the edges between them stay straight.
    expect(path.contains(at(middle, a0 + 0.002)), isTrue);
  });

  test('a small block of the strobe stays a block', () {
    // As thin as the inner band of the tuner: the corner is at most a fifth
    // of the shorter side, so the middle of each edge is still filled.
    final inner = dial.ringInner, outer = inner + 12;
    const a0 = 0.0, sweep = 0.08;
    final path = dial.roundedSegment(a0, sweep, inner, outer);
    expect(path.contains(at(inner + 6, a0 + 0.001)), isTrue);
    expect(path.contains(at(outer - 0.3, a0 + sweep / 2)), isTrue);
  });
}
