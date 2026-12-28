import 'dart:async';

import 'package:clock/clock.dart' as wall;
import 'package:flutter/foundation.dart';

import 'tuner_reading.dart';

/// What the middle of the tuner's dial says, calm enough to be read: the
/// words, their arrow and the verdict's colour change at most
/// [changesASecond] times a second, and "in tune" is left only a little past
/// where it is entered ([slack]). The strobe and the mark on the cents scale
/// follow every reading instead: they are what one tunes by.
class CalmReading extends ChangeNotifier {
  /// Words that change more often than this cannot be read.
  static const changesASecond = 4;
  static const _pause = Duration(milliseconds: 1000 ~/ changesASecond);

  /// How many cents past the tolerance a note in tune may go before the
  /// verdict changes: on the edge it would jump back and forth.
  static const slack = 2;

  /// The least time between two times a screen reader is told the cents of a
  /// note that stays flat or sharp, and how much they must have changed.
  static const spokenEvery = Duration(seconds: 3);
  static const spokenStep = 5;

  TunerReading? _latest;
  TunerReading? _shown;
  TunerReading? _spoken;
  var _inTune = false;
  var _spokenInTune = false;
  DateTime? _shownAt;
  DateTime? _spokenAt;
  Timer? _later;

  /// The reading the words speak of; null when no note is heard or held.
  TunerReading? get shown => _shown;

  /// Whether [shown] counts as in tune.
  bool get inTune => _inTune;

  /// The reading told to a screen reader (see [spokenEvery]).
  TunerReading? get spoken => _spoken;
  bool get spokenInTune => _spokenInTune;

  /// A new reading; null when the note is gone. Another tolerance or
  /// instrument is shown at once.
  void add(TunerReading? reading) {
    final before = _latest;
    _latest = reading;
    final now = wall.clock.now();
    final due = _shownAt?.add(_pause);
    if (reading == null ||
        _shown == null ||
        before == null ||
        before.tolerance != reading.tolerance ||
        before.onStrings != reading.onStrings ||
        due == null ||
        !now.isBefore(due)) {
      _show();
    } else {
      _later ??= Timer(due.difference(now), _show);
    }
  }

  void _show() {
    _later?.cancel();
    _later = null;
    final reading = _latest;
    final was = _shown, wasInTune = _inTune;
    if (reading == null) {
      _shown = _spoken = null;
      _inTune = _spokenInTune = false;
      _shownAt = _spokenAt = null;
      if (was != null) notifyListeners();
      return;
    }
    final same =
        was != null &&
        was.target == reading.target &&
        was.tolerance == reading.tolerance;
    _inTune = same && wasInTune
        ? reading.wholeCents.abs() <= reading.tolerance + slack
        : reading.inTune;
    _shown = reading;
    final now = _shownAt = wall.clock.now();
    _tell(reading, now);
    if (was == null ||
        !same ||
        wasInTune != _inTune ||
        was.wholeCents != reading.wholeCents ||
        was.played != reading.played ||
        was.frequency != reading.frequency) {
      notifyListeners();
    }
  }

  void _tell(TunerReading reading, DateTime now) {
    final told = _spoken, at = _spokenAt;
    final news =
        told == null ||
        at == null ||
        told.target != reading.target ||
        told.played != reading.played ||
        _spokenInTune != _inTune ||
        (!_inTune && told.cents.isNegative != reading.cents.isNegative) ||
        (!_inTune &&
            now.difference(at) >= spokenEvery &&
            (told.wholeCents - reading.wholeCents).abs() >= spokenStep);
    if (!news) return;
    _spoken = reading;
    _spokenInTune = _inTune;
    _spokenAt = now;
  }

  @override
  void dispose() {
    _later?.cancel();
    super.dispose();
  }
}
