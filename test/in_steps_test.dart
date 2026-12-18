import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/audio/in_steps.dart';

/// Work cut into steps (lib/audio/in_steps.dart): a touch that waits for
/// it hurries it, but the screen must still get its turn.
void main() {
  /// [count] steps of [each] busy time; the first one asks for a turn of
  /// the event loop, as a frame would, and the last says whether it came.
  Iterable<void> busy(int count, Duration each, void Function(bool) end) sync* {
    var turned = false;
    for (var i = 0; i < count; i++) {
      if (i == 0) Timer(Duration.zero, () => turned = true);
      final watch = Stopwatch()..start();
      while (watch.elapsed < each) {}
      if (i == count - 1) end(turned);
      yield null;
    }
  }

  test('hurried work still lets the screen in between slices', () async {
    final work = SlicedWork()..hurry();
    bool? screenGotATurn;
    await runInSlices(
      busy(12, const Duration(milliseconds: 10), (t) => screenGotATurn = t),
      work,
    );
    expect(screenGotATurn, isTrue);
  });

  test('hurried work takes longer slices than the ones asked for', () async {
    final work = SlicedWork()..hurry();
    bool? screenGotATurn;
    // Two steps of 10 ms: within one hurried slice, so no pause.
    await runInSlices(
      busy(2, const Duration(milliseconds: 10), (t) => screenGotATurn = t),
      work,
      slice: Duration.zero,
    );
    expect(screenGotATurn, isFalse);
    expect(hurriedSlice, greaterThan(const Duration(milliseconds: 20)));
  });
}
