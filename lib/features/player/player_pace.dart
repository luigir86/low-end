import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';

import 'player_controller.dart';

/// How long until something moves on a drawing [pixels] long of a [length] of
/// the track [player] plays: the listening point goes half a pixel on, or the
/// clock turns to the next second. A few times a second, where a frame of the
/// screen is 60 or 120.
Duration paceOf(PlayerController player, Duration length, double pixels) {
  const least = Duration(milliseconds: 16);
  if (pixels <= 0 || length <= Duration.zero) return least;
  final speed = player.speed / 100;
  final half = length.inMicroseconds / (2 * pixels) / speed;
  final second =
      (1000000 - player.position.inMicroseconds % 1000000) / speed + 1000;
  final wait = Duration(microseconds: math.min(half, second).ceil());
  return wait < least ? least : wait;
}

/// Calls [tick] at the pace of what is drawn ([pace], asked again each time)
/// rather than at every frame: a drawing that moves twice a second must not
/// keep the screen drawing sixty times. While nothing is drawn (the app
/// behind another, the screen off) it only looks now and then.
class PaceTimer {
  PaceTimer(this.tick, this.pace);

  final VoidCallback tick;
  final Duration Function() pace;

  static const _idle = Duration(seconds: 1);

  Timer? _next;

  bool get isActive => _next != null;

  /// Starts, or, already running, takes the pace anew (after a jump in the
  /// track or a new speed).
  void start() {
    _next?.cancel();
    final seen = SchedulerBinding.instance.framesEnabled;
    _next = Timer(seen ? pace() : _idle, () {
      if (seen) tick();
      start();
    });
  }

  void stop() {
    _next?.cancel();
    _next = null;
  }
}
