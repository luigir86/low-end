import 'package:material_ui/material_ui.dart';

/// Builds [builder] again only when [select], read from [listenable], gives
/// something else (by `==`): a part of the screen that shows a little of a
/// controller that changes often (the rows under Harmony's dial at every
/// bar, the Player's dial at every second of a take).
class Selected<T> extends StatefulWidget {
  const Selected({
    super.key,
    required this.listenable,
    required this.select,
    required this.builder,
  });

  final Listenable listenable;
  final T Function() select;
  final WidgetBuilder builder;

  @override
  State<Selected<T>> createState() => _SelectedState<T>();
}

class _SelectedState<T> extends State<Selected<T>> {
  late T _shown;

  @override
  void initState() {
    super.initState();
    _shown = widget.select();
    widget.listenable.addListener(_changed);
  }

  @override
  void didUpdateWidget(Selected<T> old) {
    super.didUpdateWidget(old);
    if (old.listenable != widget.listenable) {
      old.listenable.removeListener(_changed);
      widget.listenable.addListener(_changed);
    }
    // A new widget may select something else (its own closure).
    _shown = widget.select();
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    final now = widget.select();
    if (now != _shown) setState(() => _shown = now);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
