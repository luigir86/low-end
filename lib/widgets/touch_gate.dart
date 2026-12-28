import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lets [child] take only the touches [takes] accepts, given where they fall
/// in it; the others go to what is under it. For controls whose touch areas
/// overlap on a dial: the squares round Harmony's notes, and the Player's
/// middle over the grips of A and B. Screen readers are not affected.
class TouchGate extends SingleChildRenderObjectWidget {
  const TouchGate({super.key, required this.takes, required super.child});

  /// Whether the touch at `at`, from the top left of [child], is for it.
  final bool Function(Offset at) takes;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTouchGate(takes);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderTouchGate).takes = takes;
  }
}

class _RenderTouchGate extends RenderProxyBox {
  _RenderTouchGate(this.takes);

  bool Function(Offset at) takes;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      takes(position) && super.hitTest(result, position: position);
}
