import 'package:material_ui/material_ui.dart';

/// Paints [painter], and when it changes, lets the new picture rise over the
/// old one for a moment instead of jumping: a chord that comes in on the
/// ring lights up, it does not snap. Still, and with "remove animations"
/// on, it runs no frames. On a layer of its own, so that the frames of a
/// fade, or of [repaint], do not paint again what lies over it (the keys of
/// the Harmony circle, the middle).
class CrossFadePaint extends StatefulWidget {
  const CrossFadePaint({super.key, required this.painter, this.repaint});

  final CustomPainter painter;

  /// What else makes [painter] paint again (its own movements), also while
  /// it fades in.
  final Listenable? repaint;

  /// As long as the chord in the hub takes to change.
  static const duration = Duration(milliseconds: 160);

  @override
  State<CrossFadePaint> createState() => _CrossFadePaintState();
}

class _CrossFadePaintState extends State<CrossFadePaint>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: CrossFadePaint.duration,
    value: 1,
  );

  /// The picture fading out, while there is one.
  CustomPainter? _previous;

  @override
  void didUpdateWidget(CrossFadePaint old) {
    super.didUpdateWidget(old);
    if (MediaQuery.disableAnimationsOf(context) ||
        !widget.painter.shouldRepaint(old.painter)) {
      return;
    }
    final fading = _previous = old.painter;
    _controller.forward(from: 0).whenCompleteOrCancel(() {
      // A second change within the fade cancels the first: its picture is
      // no longer the one going out.
      if (mounted && _previous == fading) setState(() => _previous = null);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final previous = _previous;
    return RepaintBoundary(
      child: CustomPaint(
        painter: previous == null
            ? widget.painter
            : _CrossFade(
                previous,
                widget.painter,
                _controller,
                repaint: widget.repaint,
              ),
      ),
    );
  }
}

class _CrossFade extends CustomPainter {
  _CrossFade(this.from, this.to, this.progress, {Listenable? repaint})
    : super(
        repaint: repaint == null
            ? progress
            : Listenable.merge([progress, repaint]),
      );

  final CustomPainter from;
  final CustomPainter to;
  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeOut.transform(progress.value);
    from.paint(canvas, size);
    canvas.saveLayer(
      Offset.zero & size,
      Paint()..color = Color.fromRGBO(0, 0, 0, t),
    );
    to.paint(canvas, size);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CrossFade old) =>
      old.from != from || old.to != to || old.progress != progress;
}
