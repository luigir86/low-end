import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';

/// A thin bronze ring that leaves the edge of a dial's hub once, and fades
/// on the ring around it: the touch that starts or stops a sound was taken.
///
/// It plays only when [fire] is called from the hub's own tap, never when
/// something else starts or stops the sound, and never with "remove
/// animations" on (the ink of the touch is still there). No frames while
/// still.
class HubPulse extends StatefulWidget {
  const HubPulse({super.key, required this.child});

  final Widget child;

  /// How long the ring takes to leave and fade.
  static const duration = Duration(milliseconds: 240);

  /// How far it goes, from the hub's edge, over the hub's radius.
  static const reach = 0.3;

  /// Plays the ring of the [HubPulse] above [context], if any.
  static void fire(BuildContext context) =>
      context.findAncestorStateOfType<_HubPulseState>()?._fire();

  @override
  State<HubPulse> createState() => _HubPulseState();
}

class _HubPulseState extends State<HubPulse>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: HubPulse.duration,
  );

  void _fire() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _PulsePainter(
      progress: _controller,
      color: LowEndColors.of(context).activeFill,
    ),
    child: widget.child,
  );
}

class _PulsePainter extends CustomPainter {
  _PulsePainter({required this.progress, required this.color})
    : super(repaint: progress);

  final Animation<double> progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    final eased = Curves.easeOut.transform(t);
    final hub = size.shortestSide / 2;
    canvas.drawCircle(
      size.center(Offset.zero),
      hub * (1 + HubPulse.reach * eased),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * (1 - eased) + 1
        ..color = color.withValues(alpha: 0.9 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_PulsePainter old) =>
      old.progress != progress || old.color != color;
}
