import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart' show FrictionSimulation;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import 'metronome_controller.dart';

/// RF-MET-09: the tempo as a scale that slides under the finger, behind a
/// mark that stays still in the middle, as the dial of an old radio. It fills
/// the first row under the circle, like the tuner's cents scale.
class TempoScale extends StatefulWidget {
  const TempoScale({super.key, required this.metronome});

  final MetronomeController metronome;

  /// The width of one BPM.
  static const bpmWidth = 7.0;

  @override
  State<TempoScale> createState() => _TempoScaleState();
}

class _TempoScaleState extends State<TempoScale>
    with SingleTickerProviderStateMixin {
  /// The tempo under the mark, with its decimals while the scale moves.
  late final _position = AnimationController.unbounded(
    vsync: this,
    value: widget.metronome.bpm.toDouble(),
  );

  /// The last tempo the scale knows of: when the metronome's is another, it
  /// was changed elsewhere (−, +, TAP, a song) and the scale goes there.
  late int _known;

  /// True while the finger, or the run it left behind, chooses the tempo.
  var _choosing = false;

  MetronomeController get _metronome => widget.metronome;
  double get _min => MetronomeController.minBpm.toDouble();
  double get _max => _metronome.maxTempo.toDouble();

  @override
  void initState() {
    super.initState();
    _known = _metronome.bpm;
    _position.addListener(_choose);
    _metronome.addListener(_follow);
  }

  @override
  void didUpdateWidget(TempoScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.metronome == widget.metronome) return;
    oldWidget.metronome.removeListener(_follow);
    _metronome.addListener(_follow);
    _follow();
  }

  @override
  void dispose() {
    _metronome.removeListener(_follow);
    _position.dispose();
    super.dispose();
  }

  /// The scale has moved: the tempo under the mark is the metronome's.
  void _choose() {
    if (!_choosing) return;
    final bpm = _position.value.round();
    final change = bpm - _metronome.bpm;
    if (change == 0) return;
    _known = bpm;
    _metronome.step(change);
  }

  /// The tempo has changed: when not from here, the scale slides to it.
  void _follow() {
    if (_metronome.bpm == _known) return;
    _known = _metronome.bpm;
    _choosing = false;
    _slideTo(_known, const Duration(milliseconds: 200));
  }

  void _slideTo(int bpm, Duration duration) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _position.value = bpm.toDouble();
    } else {
      _position.animateTo(
        bpm.toDouble(),
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _down(DragDownDetails _) {
    // A touch stops a scale that is still running.
    _choosing = true;
    _position.stop();
  }

  void _drag(DragUpdateDetails details) {
    // The scale follows the finger: to the left come the faster tempos.
    _choosing = true;
    _position.value =
        (_position.value - details.primaryDelta! / TempoScale.bpmWidth).clamp(
          _min,
          _max,
        );
  }

  void _end(DragEndDetails details) {
    final velocity = -details.primaryVelocity! / TempoScale.bpmWidth;
    // As far as a list would run, and to a whole tempo.
    final run = FrictionSimulation(0.05, _position.value, velocity).finalX;
    _settle(run);
  }

  void _settle(double at) {
    final bpm = at.clamp(_min, _max).round();
    final distance = (bpm - _position.value).abs();
    _slideTo(
      bpm,
      Duration(milliseconds: math.min(150 + (distance * 25).round(), 1100)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = LowEndColors.of(context);
    final style = theme.textTheme.bodyMedium!.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final scaler = MediaQuery.textScalerOf(context);
    return ListenableBuilder(
      listenable: _metronome,
      builder: (context, _) {
        final bpm = _metronome.bpm;
        final up = bpm < _metronome.maxTempo;
        final down = bpm > MetronomeController.minBpm;
        return Semantics(
          slider: true,
          label: l10n.tempoScale,
          hint: l10n.tempoScaleHint,
          value: l10n.bpmValue('$bpm'),
          increasedValue: up ? l10n.bpmValue('${bpm + 1}') : null,
          decreasedValue: down ? l10n.bpmValue('${bpm - 1}') : null,
          onIncrease: up ? () => _metronome.step(1) : null,
          onDecrease: down ? () => _metronome.step(-1) : null,
          excludeSemantics: true,
          child: RawGestureDetector(
            key: const Key('metronomeTempoScale'),
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            gestures: {
              _ScaleDrag: GestureRecognizerFactoryWithHandlers<_ScaleDrag>(
                _ScaleDrag.new,
                (drag) => drag
                  ..onDown = _down
                  ..onUpdate = _drag
                  ..onEnd = _end
                  ..onCancel = () => _settle(_position.value),
              ),
            },
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size(
                  double.infinity,
                  math.max(60, _ScalePainter.numbersTop + scaler.scale(22)),
                ),
                painter: _ScalePainter(
                  position: _position,
                  max: _metronome.maxTempo,
                  mark: colors.pressFill,
                  tick: scheme.onSurfaceVariant,
                  minorTick: scheme.outline,
                  axis: scheme.outlineVariant,
                  style: style,
                  scaler: scaler,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Takes the finger before the pages do: it starts after 6 dp across, they
/// after 18. A drag up or down is left to a screen that scrolls.
class _ScaleDrag extends HorizontalDragGestureRecognizer {
  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) => globalDistanceMoved.abs() > 6;
}

class _ScalePainter extends CustomPainter {
  _ScalePainter({
    required this.position,
    required this.max,
    required this.mark,
    required this.tick,
    required this.minorTick,
    required this.axis,
    required this.style,
    required this.scaler,
  }) : super(repaint: position);

  final Animation<double> position;
  final int max;
  final Color mark;
  final Color tick;
  final Color minorTick;
  final Color axis;
  final TextStyle style;
  final TextScaler scaler;

  /// Where the ticks stand, and the numbers under them.
  static const _base = 31.0;
  static const numbersTop = _base + 4;

  @override
  void paint(Canvas canvas, Size size) {
    const step = TempoScale.bpmWidth;
    final middle = size.width / 2;
    final at = position.value;
    double x(num bpm) => middle + (bpm - at) * step;
    // Everything fades towards the ends: the scale goes on past them.
    double shown(double x) =>
        ((middle - (x - middle).abs()) / (size.width * 0.2)).clamp(0.0, 1.0);

    const from = MetronomeController.minBpm;
    final reach = (middle / step).ceil();
    final first = math.max(from, at.floor() - reach);
    final last = math.min(max, at.ceil() + reach);
    final paint = Paint();
    for (var bpm = first; bpm <= last; bpm++) {
      final here = x(bpm);
      final alpha = shown(here);
      if (alpha == 0) continue;
      if (bpm < last) {
        canvas.drawRect(
          Rect.fromLTRB(here, _base - 1, here + step, _base + 1),
          paint..color = axis.withValues(alpha: axis.a * alpha),
        );
      }
      final ten = bpm % 10 == 0;
      final five = bpm % 5 == 0;
      final color = five ? tick : minorTick;
      final half = ten ? 1.0 : 0.75;
      canvas.drawRect(
        Rect.fromLTRB(
          here - half,
          _base - (ten ? 20 : (five ? 14 : 8)),
          here + half,
          _base + 1,
        ),
        paint..color = color.withValues(alpha: color.a * alpha),
      );
      if (!ten) continue;
      final number = TextPainter(
        text: TextSpan(
          text: '$bpm',
          style: style.copyWith(
            color: style.color!.withValues(alpha: style.color!.a * alpha),
          ),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      number.paint(canvas, Offset(here - number.width / 2, numbersTop));
      number.dispose();
    }
    // The mark that stays still.
    canvas.drawRRect(
      RRect.fromLTRBR(
        middle - 2,
        6,
        middle + 2,
        _base + 3,
        const Radius.circular(2),
      ),
      paint..color = mark,
    );
    canvas.drawCircle(Offset(middle, 6), 6, paint);
  }

  @override
  bool shouldRepaint(_ScalePainter old) =>
      old.position != position ||
      old.max != max ||
      old.mark != mark ||
      old.tick != tick ||
      old.minorTick != minorTick ||
      old.axis != axis ||
      old.style != style ||
      old.scaler != scaler;
}
