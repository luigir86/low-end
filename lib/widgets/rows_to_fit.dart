import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Rows of text in the round middle of a dial, centred, shrunk to the room
/// they get (the tuner's reading, the Player's times).
/// When they are too tall together they all shrink alike, and that does not
/// depend on how long the words are; a row still too wide then shrinks alone,
/// in its own height, to the width of the round middle where it stands, so
/// that large text stays off the ring. Each row is scaled once: a row first
/// fitted to the width and then shrunk again with the block came out smaller
/// the larger the phone's text was.
class RowsToFit extends MultiChildRenderObjectWidget {
  const RowsToFit({required super.children, super.key});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRowsToFit();
}

class _RowParentData extends ContainerBoxParentData<RenderBox> {
  double scale = 1;

  Matrix4 get transform =>
      Matrix4.translationValues(offset.dx, offset.dy, 0)
        ..scaleByDouble(scale, scale, 1, 1);
}

class _RenderRowsToFit extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _RowParentData> {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RowParentData) {
      child.parentData = _RowParentData();
    }
  }

  @override
  void performLayout() {
    var width = 0.0, height = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      c.layout(const BoxConstraints(), parentUsesSize: true);
      width = math.max(width, c.size.width);
      height += c.size.height;
    }
    // The room is a circle: a row away from its middle has a shorter chord,
    // and the first and last stay a little off its top and bottom.
    final radius = constraints.biggest.shortestSide / 2;
    final tallest = radius.isFinite
        ? math.min(constraints.maxHeight, radius * 1.82)
        : constraints.maxHeight;
    final all = height > tallest ? tallest / height : 1.0;
    size = constraints.constrain(Size(width * all, height * all));
    double chord(double from, double to) {
      final away = math.max(from.abs(), to.abs());
      return !radius.isFinite || away >= radius
          ? size.width
          : 2 * math.sqrt(radius * radius - away * away);
    }

    var top = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      final from = top - height * all / 2;
      final row = c.size.height * all;
      // The letters do not fill the height of their line.
      final bare = row * 0.22;
      // Never less than half: the corners of the first and last lines are
      // empty, and a word must stay readable.
      final room = math.max(
        size.width / 2,
        math.min(size.width, chord(from + bare, from + row - bare)),
      );
      final scale = c.size.width * all > room ? room / c.size.width : all;
      (c.parentData! as _RowParentData)
        ..scale = scale
        ..offset = Offset(
          (size.width - c.size.width * scale) / 2,
          top + (row - c.size.height * scale) / 2,
        );
      top += row;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (var c = firstChild; c != null; c = childAfter(c)) {
      final child = c;
      context.pushTransform(
        needsCompositing,
        offset,
        (child.parentData! as _RowParentData).transform,
        (context, offset) => context.paintChild(child, offset),
      );
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply((child.parentData! as _RowParentData).transform);
  }
}
