import 'dart:async';

import 'package:flutter/foundation.dart';

/// Where a progression was heard when a change began to wait for its bar
/// line: the bar of the giro as written, how many it had then, how far into
/// the bar, and the time since.
typedef HeardPlace = ({int bar, int bars, Duration into, Stopwatch clock});

/// The bar of the old loop still heard while a progression waits for its
/// bar line, to go to another bar or to carry on in another style (see
/// HarmonyController.leavingBar): it moves on with the time, and the screen
/// is told at each of its bar lines and at the change of chord in the
/// middle of a bar of two, so that the chord row follows the sound.
class BarStillHeard {
  BarStillHeard({
    required this._barLength,
    required this._changeShare,
    required this._stillHeard,
    required this._onChange,
  });

  final Duration Function() _barLength;

  /// How far into a bar of two chords the second comes in.
  final double Function() _changeShare;

  /// Whether the controller still shows the old bar (it plays, and the
  /// change still waits): the timers stop telling the screen once not.
  final bool Function() _stillHeard;
  final VoidCallback _onChange;

  HeardPlace? _place;
  var _toBar = false;

  /// At each bar line of the old loop, and at its change of chord.
  Timer? _cross;

  /// At the bar line the new loop comes in on.
  Timer? _land;

  /// Where the old loop was heard when the wait began; null with no wait.
  HeardPlace? get place => _place;

  /// Whether the change goes to a bar the player chose, rather than to the
  /// bar that follows (a new style).
  bool get toBar => _toBar;

  /// The bar of a giro of [bars] heard now, counted from [place]; null with
  /// no wait.
  int? barOf(int bars) {
    final place = _place;
    if (place == null) return null;
    final bar = _barLength().inMicroseconds;
    final crossed = bar <= 0
        ? 0
        : (place.into + place.clock.elapsed).inMicroseconds ~/ bar;
    return (place.bar + crossed) % place.bars % bars;
  }

  /// How far into the bar heard now the old loop is; null with no wait.
  Duration? get intoBar {
    final place = _place;
    final length = _barLength().inMicroseconds;
    if (place == null || length <= 0) return null;
    return Duration(
      microseconds: (place.into + place.clock.elapsed).inMicroseconds % length,
    );
  }

  /// Follows the old loop from [place] until the change comes in.
  void follow(HeardPlace place, {required bool toBar}) {
    _place = place;
    _toBar = toBar;
    _cross?.cancel();
    final bar = _barLength();
    if (bar > Duration.zero) {
      final into =
          (place.into + place.clock.elapsed).inMicroseconds %
          bar.inMicroseconds;
      final change = (bar * _changeShare()).inMicroseconds;
      void cross(int into) {
        final next = into < change ? change : bar.inMicroseconds;
        _cross = Timer(Duration(microseconds: next - into), () {
          if (!_stillHeard()) return;
          _onChange();
          cross(next == change ? change : 0);
        });
      }

      cross(into);
    }
    _onChange();
  }

  /// Tells the screen once the new loop comes in, [left] from now: the old
  /// bar goes out of it then.
  void landIn(Duration left) {
    if (_place == null) return;
    _land?.cancel();
    _land = Timer(left, _onChange);
  }

  /// No wait any more: a new change replaces it.
  void forget() {
    _place = null;
    _toBar = false;
    _cross?.cancel();
  }

  /// Stops the timers: the sound stopped, or the controller is gone.
  void cancelTimers() {
    _land?.cancel();
    _cross?.cancel();
  }
}
