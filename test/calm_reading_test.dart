// The words in the middle of the tuner's dial change slowly enough to be read
// (RF-ACC-03), while the strobe follows every reading.

import 'dart:math' as math;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/features/tuner/calm_reading.dart';
import 'package:low_end/features/tuner/tuner_reading.dart';

TunerReading _off(double cents, {double tolerance = 5}) => TunerReading.of(
  440 * math.pow(2, cents / 1200).toDouble(),
  tolerance: tolerance,
);

void main() {
  void calm(
    String name,
    void Function(FakeAsync async, CalmReading calm) body,
  ) => test(name, () {
    fakeAsync((async) {
      final calm = CalmReading();
      body(async, calm);
      calm.dispose();
    });
  });

  calm('changes at most four times a second, and ends on the last', (
    async,
    calm,
  ) {
    var changes = 0;
    calm.addListener(() => changes++);
    // Twenty readings a second for two seconds, never the same.
    for (var i = 0; i < 40; i++) {
      calm.add(_off(10 + i / 2));
      async.elapse(const Duration(milliseconds: 50));
    }
    expect(changes, inInclusiveRange(7, 9));
    async.elapse(const Duration(milliseconds: 250));
    expect(calm.shown!.wholeCents, 30);
  });

  calm('a note after silence shows at once, and so does its end', (
    async,
    calm,
  ) {
    calm.add(_off(3));
    expect(calm.shown, isNotNull);
    expect(calm.inTune, isTrue);
    calm.add(null);
    expect(calm.shown, isNull);
    calm.add(_off(-20));
    expect(calm.shown!.wholeCents, -20);
    expect(calm.inTune, isFalse);
  });

  calm('in tune is entered at five cents and left past seven', (async, calm) {
    void hear(double cents) {
      calm.add(_off(cents));
      async.elapse(const Duration(milliseconds: 300));
    }

    hear(6);
    expect(calm.inTune, isFalse);
    hear(5);
    expect(calm.inTune, isTrue);
    hear(7);
    expect(calm.inTune, isTrue);
    hear(8);
    expect(calm.inTune, isFalse);
    hear(7);
    expect(calm.inTune, isFalse);
  });

  calm('another tolerance counts at once', (async, calm) {
    calm
      ..add(_off(7))
      ..add(_off(7, tolerance: 10));
    expect(calm.inTune, isTrue);
    calm.add(_off(7, tolerance: 2));
    expect(calm.inTune, isFalse);
  });

  calm('the cents are told to a screen reader now and then', (async, calm) {
    final told = <int>[];
    void hear(double cents, [int ms = 300]) {
      calm.add(_off(cents));
      final now = calm.spoken!.wholeCents;
      if (told.isEmpty || told.last != now) told.add(now);
      async.elapse(Duration(milliseconds: ms));
    }

    // The peg turned slowly for some four seconds, from 40 cents flat.
    for (var cents = -40.0; cents <= 0; cents += 3) {
      hear(cents);
    }
    // First, after three seconds, and in tune.
    expect(told, [-40, -10, -4]);
    expect(calm.spokenInTune, isTrue);
  });
}
