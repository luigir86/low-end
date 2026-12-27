import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../../app/style.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/row_controls.dart' show rowLineHeight;
import 'clock_text.dart';
import 'flag_drag.dart';
import 'flag_painter.dart';
import 'player_controller.dart';
import 'player_pace.dart';
import 'ring_window.dart';
import 'track_peaks.dart';

/// A full-track waveform that zooms to the marked passage (RF-PLY-17).
/// Drag a handle to refine an endpoint or tap the waveform to seek.
class PassageStrip extends StatefulWidget {
  const PassageStrip({super.key, required this.player, this.empty = false});

  final PlayerController player;

  /// Drawn as with no track open: while a take is being recorded.
  final bool empty;

  /// Marks the strip, for tests.
  static const stripKey = Key('playerStrip');

  /// The tallest the strip is at normal text size, in logical pixels.
  static const height = LowEndShape.controlRowHeight;

  /// The box is drawn this much in from the top and bottom of the strip:
  /// as tall as the buttons and fields of the rows under it (56 dp in a
  /// 64 dp row), so that the gaps between all the rows look the same. The
  /// whole height still takes a touch.
  static const inset = (height - 2 * 16 - rowLineHeight) / 2;

  /// Room on each side, so that a pole at the very start or end of the track
  /// can still be taken.
  static const margin = 12.0;

  /// How far from a pole, sideways, a finger may land and still take it
  /// (a 48 dp target).
  static const reach = 24.0;

  /// How far the strip's sliders move a flag for one step of a screen
  /// reader's increase or decrease.
  static const readerStep = PlayerController.coarseStep;

  /// Within this distance of an end of the strip, a held pole pushes the
  /// strip wider that way.
  static const edgeZone = 24.0;

  /// How often, and by how much of the window, the strip widens while
  /// pushed: about half the window more each second, at least 20 ms a step.
  static const pushTick = Duration(milliseconds: 16);
  static const pushRate = 0.01;
  static const pushMin = Duration(milliseconds: 20);

  @override
  State<PassageStrip> createState() => _PassageStripState();
}

class _PassageStripState extends State<PassageStrip>
    with SingleTickerProviderStateMixin {
  late final _pace = PaceTimer(
    _tick,
    () =>
        paceOf(widget.player, _window.length, _width - 2 * PassageStrip.margin),
  );

  /// Whether the section is the one on the screen.
  var _seen = true;

  /// Where the track is, read as it moves while it plays.
  final _position = ValueNotifier<Duration>(Duration.zero);

  /// The window on its way from [_from] to [_to] (RF-PLY-17): [_morph] runs
  /// from 0 to 1.
  late final AnimationController _morph = AnimationController(vsync: this)
    ..value = 1;
  late RingWindow _from, _to;

  /// Waits for A and B to be left alone before the window fits them.
  Timer? _quiet;

  var _width = 0.0;
  LoopEdge? _held;
  var _moved = false;
  var _downAt = Offset.zero;
  var _offset = Duration.zero;
  var _fingerAt = Duration.zero;
  var _reduce = false;

  /// A pole held against an edge widens the window that way (-1 left, 1
  /// right), a little every frame, as a text selection scrolls.
  Timer? _push;
  var _pushWay = 0;

  RingWindow get _window =>
      _from.lerp(_to, Easing.standard.transform(_morph.value.clamp(0.0, 1.0)));

  @override
  void initState() {
    super.initState();
    widget.player.addListener(_sync);
    _to = _from = _wanted();
    _read();
  }

  @override
  void didUpdateWidget(PassageStrip old) {
    super.didUpdateWidget(old);
    if (old.player == widget.player) return;
    old.player.removeListener(_sync);
    widget.player.addListener(_sync);
    _sync();
  }

  @override
  void dispose() {
    widget.player.removeListener(_sync);
    _quiet?.cancel();
    _push?.cancel();
    _pace.stop();
    _morph.dispose();
    _position.dispose();
    super.dispose();
  }

  /// Never changes: what the strip listens to while it has no wave.
  static final _still = ValueNotifier(0);

  void _read() => _position.value = widget.player.position;

  /// While the track plays: the playhead moves once it has gone half a
  /// pixel (see [paceOf]).
  void _tick() {
    final at = widget.player.position;
    if (movedHalfPixel(
      _position.value,
      at,
      length: _window.length,
      pixels: _width - 2 * PassageStrip.margin,
    )) {
      _position.value = at;
    }
  }

  RingWindow _wanted() {
    final player = widget.player;
    final a = player.loopStart, b = player.loopEnd;
    if (a == null || b == null) return RingWindow.whole(player.duration);
    return RingWindow.passage(a, b, player.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _seen = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  /// It follows the track only while it plays and is seen, to save battery.
  void _sync() {
    _read();
    widget.player.isPlaying && _seen ? _pace.start() : _pace.stop();
    _retarget();
  }

  /// The window fits the passage after [PlayerController.settleAfter] of
  /// quiet and with no pole held, so that the strip stays still under the
  /// finger and under the arrows.
  void _retarget() {
    if (!mounted) return;
    final wanted = _wanted();
    if (wanted == _to) {
      _quiet?.cancel();
      return;
    }
    if (_held != null) return;
    _quiet?.cancel();
    _quiet = Timer(PlayerController.settleAfter, () {
      if (!mounted || _held != null) return;
      final again = _wanted();
      if (again == _to) return;
      if (_reduce) {
        setState(() => _from = _to = again);
        return;
      }
      _from = _window;
      _to = again;
      _morph
        ..duration = Durations.short4
        ..forward(from: 0);
    });
  }

  String _clock(Duration time, AppLocalizations l10n) => clockText(
    time,
    hundredths: true,
    decimalSeparator: l10n.localeName == 'en' ? '.' : ',',
  );

  double _x(RingWindow window, Duration time) =>
      PassageStrip.margin +
      window.fractionOf(time) * (_width - 2 * PassageStrip.margin);

  Duration _timeAt(double dx) => _window.timeAtFraction(
    (dx - PassageStrip.margin) / math.max(1, _width - 2 * PassageStrip.margin),
  );

  /// The flag under [at]: its pole within reach, sideways, or its pennant;
  /// of two, the nearer.
  LoopEdge? _flagAt(Offset at) {
    final player = widget.player;
    final a = player.loopStart, b = player.loopEnd;
    if (a == null || b == null || _width <= 0) return null;
    final window = _window;
    LoopEdge? best;
    var bestAway = double.infinity;
    for (final (edge, time) in [(LoopEdge.start, a), (LoopEdge.end, b)]) {
      final away = (at.dx - _x(window, time)).abs();
      if (away <= PassageStrip.reach && away < bestAway) {
        best = edge;
        bestAway = away;
      }
    }
    return best;
  }

  void _down(DragDownDetails details) {
    final edge = _flagAt(details.localPosition);
    _held = edge;
    _moved = false;
    if (edge == null) return;
    _downAt = details.localPosition;
    final player = widget.player;
    final end = edge == LoopEdge.start ? player.loopStart : player.loopEnd;
    _fingerAt = _timeAt(details.localPosition.dx);
    _offset = (end ?? _fingerAt) - _fingerAt;
  }

  void _move(DragUpdateDetails details) {
    final edge = _held;
    if (edge == null) return;
    if (!_moved) {
      if ((details.localPosition - _downAt).distance < kTouchSlop) return;
      _moved = true;
      HapticFeedback.selectionClick();
    }
    final dx = details.localPosition.dx;
    _pushTowards(
      dx < PassageStrip.margin + PassageStrip.edgeZone
          ? -1
          : dx > _width - PassageStrip.margin - PassageStrip.edgeZone
          ? 1
          : 0,
    );
    final window = _window;
    _fingerAt = _timeAt(details.localPosition.dx);
    final to = _fingerAt + _offset;
    // Stops at the ends of the track and of the window shown; the player
    // keeps a second from the other flag.
    widget.player.moveEdge(
      edge,
      to < window.from ? window.from : (to > window.to ? window.to : to),
    );
  }

  void _pushTowards(int way) {
    if (way == _pushWay) return;
    _pushWay = way;
    _push?.cancel();
    _push = way == 0
        ? null
        : Timer.periodic(PassageStrip.pushTick, (_) => _pushOnce());
  }

  /// Widens the window by a step on the side of [_pushWay] and takes the
  /// held flag to its new edge, up to the ends of the track.
  void _pushOnce() {
    final edge = _held;
    if (!mounted || edge == null || _pushWay == 0) return _pushTowards(0);
    final player = widget.player;
    final window = _window;
    final step = Duration(
      microseconds: math.max(
        (window.length.inMicroseconds * PassageStrip.pushRate).round(),
        PassageStrip.pushMin.inMicroseconds,
      ),
    );
    final RingWindow wider;
    if (_pushWay > 0) {
      final to = window.to + step;
      wider = RingWindow(
        window.from,
        to > player.duration ? player.duration : to,
      );
    } else {
      final from = window.from - step;
      wider = RingWindow(from.isNegative ? Duration.zero : from, window.to);
    }
    if (wider == window) return;
    setState(() {
      _from = _to = wider;
      _morph.value = 1;
    });
    player.moveEdge(edge, _pushWay > 0 ? wider.to : wider.from);
  }

  void _end() {
    _pushTowards(0);
    final edge = _held;
    if (edge == null) return;
    final moved = _moved;
    _held = null;
    _moved = false;
    // Touched, not dragged: the flag becomes the one the arrows move.
    if (!moved) widget.player.focus(edge);
    _retarget();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final player = widget.player;
    _reduce = MediaQuery.disableAnimationsOf(context);
    final scale = MediaQuery.textScalerOf(context);
    // With large text the flags grow and the strip with them.
    final height = math.max(PassageStrip.height, 2 * scale.scale(20) + 24);
    final empty = widget.empty;
    final a = empty ? null : player.loopStart;
    final b = empty ? null : player.loopEnd;
    final peaks = empty ? null : player.peaks;
    final looping = !empty && player.looping;
    _StripPainter strip(RingWindow window, {bool pennants = false}) =>
        _StripPainter(
          window: window,
          // The labels draw no wave: they do not change as it is read.
          peaks: pennants ? null : peaks,
          start: a,
          end: b,
          active: player.activeEdge,
          looping: looping,
          colors: FlagColors.of(theme, looping: looping),
          fill: theme.colorScheme.outlineVariant,
          outline: theme.colorScheme.outline,
          tick: theme.colorScheme.onSurfaceVariant,
          wave: theme.colorScheme.secondary,
          startLabel: a == null ? '' : 'A ${_clock(a, l10n)}',
          endLabel: b == null ? '' : '${_clock(b, l10n)} B',
          textScaler: scale,
          peaksVersion: pennants ? 0 : peaks?.version ?? 0,
          pennants: pennants,
        );
    return SizedBox(
      key: PassageStrip.stripKey,
      width: double.infinity,
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _width = constraints.maxWidth;
          return Stack(
            fit: StackFit.expand,
            children: [
              AnimatedBuilder(
                animation: _morph,
                builder: (context, _) {
                  final window = empty
                      ? RingWindow.whole(Duration.zero)
                      : _window;
                  return RepaintBoundary(
                    child: ExcludeSemantics(
                      child: ListenableBuilder(
                        // The wave as it is read; the playhead has its own
                        // layer below, so nothing here follows the track.
                        listenable: peaks ?? _still,
                        builder: (context, _) => CustomPaint(
                          size: Size(constraints.maxWidth, height),
                          painter: strip(window),
                        ),
                      ),
                    ),
                  );
                },
              ),
              // No listening point on an empty strip: a lone line there
              // read as a text cursor.
              if (!empty)
                RepaintBoundary(
                  child: ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: _morph,
                      builder: (context, _) => CustomPaint(
                        painter: _CursorPainter(
                          position: _position,
                          window: _window,
                          margin: PassageStrip.margin,
                          color: theme.colorScheme.onSurface,
                          outline: theme.colorScheme.surface,
                        ),
                      ),
                    ),
                  ),
                ),
              // The labels of A and B over the listening point.
              if (a != null || b != null)
                RepaintBoundary(
                  child: ExcludeSemantics(
                    child: AnimatedBuilder(
                      animation: _morph,
                      builder: (context, _) => CustomPaint(
                        size: Size(constraints.maxWidth, height),
                        painter: strip(_window, pennants: true),
                      ),
                    ),
                  ),
                ),
              // The poles, as sliders for a screen reader: an increase or a
              // decrease moves the flag by a tenth of a second (RF-PLY-16).
              if (a != null && b != null)
                for (final (edge, time) in [
                  (LoopEdge.start, a),
                  (LoopEdge.end, b),
                ])
                  Positioned(
                    left: math.max(0, _x(_window, time) - PassageStrip.reach),
                    width: PassageStrip.reach * 2,
                    top: 0,
                    bottom: 0,
                    child: Semantics(
                      slider: true,
                      label: edge == LoopEdge.start
                          ? l10n.playerStartAt(_clock(time, l10n))
                          : l10n.playerEndAt(_clock(time, l10n)),
                      onIncrease: () =>
                          player.nudge(edge, PassageStrip.readerStep),
                      onDecrease: () =>
                          player.nudge(edge, -PassageStrip.readerStep),
                      child: const SizedBox.expand(),
                    ),
                  ),
              // A pole is dragged at once; elsewhere this does not take part,
              // so that a swipe changes section and a touch moves the
              // listening point.
              RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                gestures: {
                  FlagDrag: GestureRecognizerFactoryWithHandlers<FlagDrag>(
                    () => FlagDrag(flagAt: _flagAt),
                    (drag) => drag
                      ..onDown = _down
                      ..onUpdate = _move
                      ..onEnd = ((_) => _end())
                      ..onCancel = _end,
                  ),
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapUp: (details) =>
                      player.seek(_timeAt(details.localPosition.dx)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The base, the ticks, the wave of the window and the flags.
class _StripPainter extends CustomPainter {
  _StripPainter({
    required this.window,
    required this.peaks,
    required this.start,
    required this.end,
    required this.active,
    required this.looping,
    required this.colors,
    required this.fill,
    required this.outline,
    required this.tick,
    required this.wave,
    required this.startLabel,
    required this.endLabel,
    required this.textScaler,
    required this.peaksVersion,
    this.pennants = false,
  });

  /// Only the labels of A and B, on a layer of their own over the
  /// listening point, so that the line never crosses their words; without
  /// it, all the rest.
  final bool pennants;

  final RingWindow window;
  final TrackPeaks? peaks;
  final Duration? start;
  final Duration? end;
  final LoopEdge active;
  final bool looping;
  final FlagColors colors;
  final Color fill;
  final Color outline;
  final Color tick;
  final Color wave;
  final String startLabel;
  final String endLabel;
  final TextScaler textScaler;
  final int peaksVersion;

  static const _radius = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (pennants) return _paintPennants(canvas, size);
    const inset = PassageStrip.inset;
    final box = RRect.fromRectAndRadius(
      Rect.fromLTRB(0, inset, size.width, size.height - inset),
      const Radius.circular(_radius),
    );
    canvas
      ..drawRRect(box, Paint()..color = fill)
      ..drawRRect(
        box,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    if (window.length <= Duration.zero) return;
    final inner = size.width - 2 * PassageStrip.margin;
    double x(Duration t) => PassageStrip.margin + window.fractionOf(t) * inner;

    if (start != null && end != null) {
      canvas.drawRect(
        Rect.fromLTRB(x(start!), inset, x(end!), size.height - inset),
        Paint()
          ..color = colors.primary.withValues(alpha: looping ? 0.14 : 0.08),
      );
    }

    // The ticks, on the top edge, on the true multiples of the track.
    final ticks = Paint()
      ..color = tick
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final time in tickTimes(window)) {
      canvas.drawLine(
        Offset(x(time), inset),
        Offset(x(time), inset + 6),
        ticks,
      );
    }

    // The wave, one value every two logical pixels at most, and never more
    // than the frames of the window.
    final read = peaks;
    final pennantH = math.max(20.0, textScaler.scale(20));
    // Between the pennants, once there is one; until then, the whole strip.
    final edge = start == null && end == null ? inset + 6.0 : pennantH;
    final top = edge + 2, bottom = size.height - edge - 2;
    if (read != null && read.length > 0 && bottom > top) {
      final count = math.max(
        0,
        math.min(
          (inner / 2).floor(),
          window.length.inMicroseconds ~/ TrackPeaks.frame.inMicroseconds,
        ),
      );
      if (count > 0) {
        final heights = read.heights(window.from, window.to, count);
        final middle = (top + bottom) / 2, reach = (bottom - top) / 2;
        final path = Path();
        var drawn = 0;
        for (var i = 0; i < count; i++) {
          final h = heights[i];
          if (h.isNaN) break;
          final half = reach * (0.02 + 0.98 * h);
          final left = PassageStrip.margin + inner * i / count;
          path.addRect(
            Rect.fromLTRB(
              left,
              middle - half,
              left + inner / count,
              middle + half,
            ),
          );
          drawn++;
        }
        if (drawn > 0) {
          final a = start, b = end;
          canvas.drawPath(path, Paint()..color = wave);
          if (looping && a != null && b != null) {
            canvas
              ..save()
              ..clipRect(Rect.fromLTRB(x(a), 0, x(b), size.height))
              ..drawPath(path, Paint()..color = colors.primary)
              ..restore();
          }
        }
      }
    }

    // The poles: the label of each is drawn over the listening point.
    for (final time in [start, end]) {
      if (time == null) continue;
      final px = x(time);
      canvas.drawLine(
        Offset(px, inset),
        Offset(px, size.height - inset),
        Paint()
          ..color = colors.primary
          ..strokeWidth = 2.5,
      );
    }
  }

  /// The pennants of A and B: the active flag solid, the other hollow.
  void _paintPennants(Canvas canvas, Size size) {
    const inset = PassageStrip.inset;
    if (window.length <= Duration.zero) return;
    final inner = size.width - 2 * PassageStrip.margin;
    double x(Duration t) => PassageStrip.margin + window.fractionOf(t) * inner;
    final pennantH = math.max(20.0, textScaler.scale(20));
    for (final (edge, time, label) in [
      (LoopEdge.start, start, startLabel),
      (LoopEdge.end, end, endLabel),
    ]) {
      if (time == null) continue;
      final px = x(time);
      final look = edge == active ? FlagLook.solid : FlagLook.hollow;
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: (colors.style ?? const TextStyle()).copyWith(
            fontWeight: FontWeight.w700,
            fontSize: (pennantH * 0.72).clamp(9.0, 16.0),
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final w = text.width + 12;
      text.dispose();
      final isStart = edge == LoopEdge.start;
      var left = isStart ? px : px - w;
      left = left.clamp(0.0, math.max(0.0, size.width - w));
      final topY = isStart ? inset : size.height - inset - pennantH;
      paintPennant(
        canvas,
        Rect.fromLTWH(left, topY, w, pennantH),
        label,
        look,
        colors,
      );
    }
  }

  @override
  bool shouldRepaint(_StripPainter old) {
    if (old.pennants != pennants) return true;
    // What both layers draw: where A and B are, and how.
    final flags =
        old.window != window ||
        old.start != start ||
        old.end != end ||
        old.active != active ||
        old.looping != looping ||
        old.colors != colors ||
        old.textScaler != textScaler;
    if (flags) return true;
    // Then the labels' words, or the strip with its wave and ticks.
    return pennants
        ? old.startLabel != startLabel || old.endLabel != endLabel
        : old.fill != fill ||
              old.outline != outline ||
              old.tick != tick ||
              old.wave != wave ||
              old.peaksVersion != peaksVersion;
  }
}

/// The listening point on the strip: a vertical line over the whole height,
/// a light stroke over a wider dark one.
class _CursorPainter extends CustomPainter {
  _CursorPainter({
    required this.position,
    required this.window,
    required this.margin,
    required this.color,
    required this.outline,
  }) : super(repaint: position);

  final ValueListenable<Duration> position;
  final RingWindow window;
  final double margin;
  final Color color;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final at = position.value;
    // Only inside the window shown.
    if (at < window.from || at > window.to) return;
    final x = margin + window.fractionOf(at) * (size.width - 2 * margin);
    final from = Offset(x, PassageStrip.inset - 2);
    final to = Offset(x, size.height - PassageStrip.inset + 2);
    canvas
      ..drawLine(
        from,
        to,
        Paint()
          ..color = outline
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      )
      ..drawLine(
        from,
        to,
        Paint()
          ..color = color
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(_CursorPainter old) =>
      old.window != window || old.color != color || old.outline != outline;
}
