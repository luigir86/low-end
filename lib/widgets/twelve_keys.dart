import 'package:material_ui/material_ui.dart';

import '../app/style.dart';
import '../app/theme.dart';

/// One of the [TwelveKeys].
typedef TwelveKey = ({
  /// What is written on it: "Sol", "Mi−".
  String text,

  /// What a screen reader says in its place: "Mi minore".
  String? spoken,

  /// One of the usual ones, in stronger ink on a lighter ground.
  bool strong,
  bool selected,
  VoidCallback onTap,
});

/// Twelve buttons, six to a line: the twelve notes, or a chord on each of
/// them. The one selected is ivory, as every choice taken.
class TwelveKeys extends StatelessWidget {
  const TwelveKeys(this.keys, {super.key});

  final List<TwelveKey> keys;

  /// The key of the button at [index], for tests.
  static Key at(int index) => Key('twelveKey$index');

  static const _perLine = 6;
  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var from = 0; from < keys.length; from += _perLine) ...[
        if (from > 0) const SizedBox(height: _gap),
        Row(
          children: [
            for (var i = from; i < from + _perLine; i++) ...[
              if (i > from) const SizedBox(width: _gap),
              Expanded(child: _button(context, i)),
            ],
          ],
        ),
      ],
    ],
  );

  Widget _button(BuildContext context, int index) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = LowEndColors.of(context);
    final (:text, :spoken, :strong, :selected, :onTap) = keys[index];
    return Semantics(
      key: at(index),
      button: true,
      selected: selected,
      label: spoken ?? text,
      onTap: onTap,
      excludeSemantics: true,
      child: SizedBox(
        height: kMinInteractiveDimension,
        child: Material(
          color: selected
              ? colors.activeFill
              : strong
              ? scheme.outlineVariant
              : scheme.surfaceContainerHigh,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LowEndShape.fieldRadius),
            side: selected
                ? BorderSide.none
                : BorderSide(color: scheme.outline),
          ),
          child: InkWell(
            onTap: onTap,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: strong || selected
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: selected
                          ? colors.onActiveFill
                          : strong
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
