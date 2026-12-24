import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'festive.dart';

/// Continues the native/web splash over the live app, without gating input or
/// delaying its construction. On a holiday the lion stays whole for
/// [LowEndBrand.festiveHold] before it fades, so that its detail is seen.
/// Used only at the process entry point.
class StartupReveal extends StatefulWidget {
  const StartupReveal({super.key, required this.child, this.now});

  final Widget child;

  /// Today's date, for the holidays on the lion; the phone's clock when null.
  final DateTime? now;

  @override
  State<StartupReveal> createState() => _StartupRevealState();
}

class _StartupRevealState extends State<StartupReveal>
    with SingleTickerProviderStateMixin {
  late final DateTime _now = widget.now ?? DateTime.now();
  late final Festivity? _festivity = festivityOn(_now);

  /// How long the lion stays before it fades: only on a holiday.
  late final Duration _hold = _festivity == null
      ? Duration.zero
      : LowEndBrand.festiveHold;

  /// The part of [_controller] that is the hold.
  late final double _held =
      _hold.inMicroseconds / (_hold + LowEndBrand.transition).inMicroseconds;

  /// The hold, then the fade. It keeps its length with animations off, when
  /// it is only the hold and nothing moves.
  late final _controller =
      AnimationController(
        vsync: this,
        duration: _hold + LowEndBrand.transition,
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _finished = true);
        }
      });
  late final Animation<double> _opacity = ReverseAnimation(
    _controller.drive(CurveTween(curve: Interval(_held, 1))),
  );
  bool _started = false;
  bool _finished = false;

  void _reveal() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final features = View.of(context)
          .platformDispatcher
          .accessibilityFeatures;
      if (features.accessibleNavigation ||
          (features.disableAnimations && _festivity == null)) {
        setState(() => _finished = true);
      } else if (features.disableAnimations) {
        _controller.animateTo(_held, duration: _hold);
      } else {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    textDirection: TextDirection.ltr,
    fit: StackFit.expand,
    children: [
      widget.child,
      if (!_finished)
        IgnorePointer(
          child: ExcludeSemantics(
            child: FadeTransition(
              opacity: _opacity,
              child: ColoredBox(
                color: LowEndBrand.palette.brand,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final extent = math.min(
                      LowEndBrand.splashExtent,
                      constraints.biggest.shortestSide,
                    );
                    final lion = Image.asset(
                      LowEndBrand.mark,
                      width: extent,
                      height: extent,
                      frameBuilder: (context, child, frame, synchronous) {
                        if (frame != null) _reveal();
                        return child;
                      },
                      errorBuilder: (context, error, stack) {
                        // A missing image must never trap the startup layer.
                        _reveal();
                        return const SizedBox.shrink();
                      },
                    );
                    final festivity = _festivity;
                    return Center(
                      child: festivity == null
                          ? lion
                          : CustomPaint(
                              foregroundPainter: FestivePainter(
                                festivity,
                                year: newYearOf(_now),
                              ),
                              child: lion,
                            ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
