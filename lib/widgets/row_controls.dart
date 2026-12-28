import 'package:material_ui/material_ui.dart';

import '../app/style.dart';
import '../app/theme.dart';

/// The pieces of the row of controls under a dial, shared by the metronome,
/// the harmony and the tuner so that the three look the same: a field with
/// its name on the border, round-cornered chips and a plain icon
/// button in the primary colour (like the sound options).

/// A field in the style of the chord menu: its [label] written on the
/// border, the current [value] inside, a caret to say a touch opens a
/// choice. With [showLabel] false the border stays bare, as for the time
/// signature, where "4/4" says it all; the [label] is still what a screen
/// reader announces.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.showLabel = true,
    this.spoken,
    this.display,
    this.leading,
    this.accent = false,
    this.fitValue = false,
    this.typed = false,
    this.onClear,
    this.clearTooltip,
  });

  final String label;
  final bool showLabel;
  final String value;

  /// What a screen reader says in place of [value]: "72 BPM" for "72".
  final String? spoken;

  /// Shown in place of [value] (the notes of a subdivision); [value] is
  /// still what a screen reader says.
  final Widget? display;

  /// An icon before the value, always at its full size.
  final Widget? leading;

  /// The value and the border in the accent: a setting away from its usual
  /// value (the Player slowed down), to be noticed at a glance.
  final bool accent;

  /// A short value that must never be cut ("100%", "4/4", "440 Hz"): in a
  /// narrow field with large text it shrinks a little instead of ending
  /// in "…".
  final bool fitValue;

  /// The value is typed in a sheet of numbers (a tempo, the reference
  /// A), not picked from a list: a pencil in place of the caret.
  final bool typed;

  /// Null: the field is dimmed and does nothing.
  final VoidCallback? onTap;

  /// With it, an X in place of the caret empties the field (the Player's
  /// track): a button of its own, named [clearTooltip].
  final VoidCallback? onClear;
  final String? clearTooltip;

  @override
  Widget build(BuildContext context) {
    final field = _field(context);
    if (onClear == null) return field;
    return Stack(
      children: [
        field,
        PositionedDirectional(
          end: 0,
          top: 0,
          bottom: 0,
          child: Center(
            child: IconButton(
              tooltip: clearTooltip,
              onPressed: onClear,
              icon: const Icon(Icons.close),
            ),
          ),
        ),
      ],
    );
  }

  Widget _field(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: label,
      value: spoken ?? value,
      excludeSemantics: true,
      enabled: onTap != null,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.38 : 1,
        child: InkWell(
          borderRadius: BorderRadius.circular(LowEndShape.fieldRadius),
          onTap: onTap,
          child: InputDecorator(
            decoration: InputDecoration(
              // Shrunk to fit rather than cut short with large text.
              label: showLabel
                  ? FittedBox(fit: BoxFit.scaleDown, child: Text(label))
                  : null,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(LowEndShape.fieldRadius),
                ),
              ),
              enabledBorder: accent
                  ? OutlineInputBorder(
                      borderRadius: const BorderRadius.all(
                        Radius.circular(LowEndShape.fieldRadius),
                      ),
                      borderSide: BorderSide(
                        color: LowEndColors.of(context).pressFill,
                      ),
                    )
                  : null,
              contentPadding: const EdgeInsets.fromLTRB(12, 16, 4, 16),
              // The X lies over this room, as wide as its touch.
              suffixIcon: onClear == null
                  ? Icon(
                      typed ? Icons.edit_outlined : Icons.arrow_drop_down,
                      size: typed ? 18 : null,
                    )
                  : const SizedBox(width: kMinInteractiveDimension - 4),
              suffixIconConstraints: const BoxConstraints(
                minWidth: 28,
                minHeight: 24,
              ),
            ),
            child: switch (leading) {
              null => _value(context, theme),
              final icon => Row(
                children: [
                  IconTheme.merge(
                    data: IconThemeData(
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                    child: icon,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: _value(context, theme)),
                ],
              ),
            },
          ),
        ),
      ),
    );
  }

  Widget _value(BuildContext context, ThemeData theme) {
    final text =
        display ??
        Text(
          value,
          maxLines: 1,
          overflow: fitValue ? TextOverflow.visible : TextOverflow.ellipsis,
          softWrap: false,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: accent ? LowEndColors.of(context).pressFill : null,
          ),
        );
    if (!fitValue) return text;
    // The field keeps the height of a whole line, as tall as the buttons
    // beside it; only the words shrink.
    return Stack(
      children: [
        SizedBox(
          width: double.infinity,
          child: Text('', style: theme.textTheme.bodyLarge),
        ),
        Positioned.fill(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: text,
          ),
        ),
      ],
    );
  }
}

/// The height of a line of text in a row, and the padding above and below
/// the label of a button that makes it as tall as the field beside it (a
/// line, 16 dp of padding on both sides).
const rowLineHeight = 24.0;
const rowButtonPadding = 16.0;

/// Room a [RowButton] takes round its label, across.
const rowButtonInset = 24.0;

/// The space between two blocks of a row (a field, a button), the same in
/// every row of every section.
const rowGap = 8.0;

/// A button of the row: TAP, −, +. Filled in the colour of what
/// can be touched, round, and square while it is pressed (Material 3
/// Expressive). With [onPressed] null it is dimmed (the end of a range).
///
/// With [toggled] it is a switch rather than an action: only an edge while
/// off, in the colour of what is active and square while on, so that the
/// state is told by the shape as well as by the colour.
class RowButton extends StatelessWidget {
  const RowButton({
    super.key,
    required this.label,
    this.tooltip,
    this.onPressed,
    this.toggled,
    this.outlined = false,
  });

  final Widget label;
  final String? tooltip;
  final VoidCallback? onPressed;

  /// Null for a plain button.
  final bool? toggled;

  /// Only the edge, as a toggle that is off: REC, which turns into the Stop
  /// of the recording.
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    // At least as tall as a line of text, so that an icon button grows with
    // large text as the field beside it does.
    final content = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: MediaQuery.textScalerOf(context).scale(rowLineHeight),
      ),
      child: Center(widthFactor: 1, child: label),
    );
    // What a screen reader says: the tooltip is the name of an icon, and a
    // toggle is on or off.
    final named = tooltip == null && toggled == null
        ? content
        : Semantics(label: tooltip, toggled: toggled, child: content);
    const padding = EdgeInsets.symmetric(
      horizontal: rowButtonInset / 2,
      vertical: rowButtonPadding,
    );
    final theme = Theme.of(context);
    final colors = LowEndColors.of(context);
    final on = toggled ?? false;
    // Off (nothing to do yet) it is only an outline, as a switch that is
    // off: a grey disc drew the eye more than the buttons that work.
    final edged = outlined || toggled == false || onPressed == null;
    final edge = colors.pressFill;
    final button = FilledButton(
      onPressed: onPressed,
      style:
          FilledButton.styleFrom(
            // Material's own shapes for a button of this height.
            sizeVariant: ButtonSizeVariant.medium,
            shapeVariant: on
                ? ButtonShapeVariant.square
                : ButtonShapeVariant.round,
            textStyle: theme.textTheme.labelLarge,
            backgroundColor: edged
                ? Colors.transparent
                : on
                ? colors.activeFill
                : colors.pressFill,
            foregroundColor: edged
                ? edge
                : on
                ? colors.onActiveFill
                : colors.onPressFill,
            disabledBackgroundColor: edged ? Colors.transparent : null,
            // No shadow under the pointer behind a button you see through.
            elevation: edged ? 0 : null,
            padding: padding,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            animationDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : null,
          ).copyWith(
            side: edged
                ? WidgetStateProperty.resolveWith(
                    (states) => BorderSide(
                      width: 1.5,
                      color: states.contains(WidgetState.disabled)
                          ? theme.colorScheme.outlineVariant
                          : edge,
                    ),
                  )
                : null,
          ),
      child: named,
    );
    return tooltip == null
        ? button
        : Tooltip(message: tooltip, excludeFromSemantics: true, child: button);
  }
}

/// The text of a [RowButton]: bold, the size of a body.
TextStyle? rowButtonStyle(BuildContext context, {Color? color}) =>
    Theme.of(context).textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );

/// The icon button of a row (the example songs, the style): boxed
/// like the buttons beside it, with its icon in the ink of their text, so
/// that the row is a line of equal blocks. The gap before it is its own, or the gap after it when it
/// [leads] the row (the example songs).
class RowIconButton extends StatelessWidget {
  const RowIconButton({
    super.key,
    this.icon,
    this.picture,
    required this.tooltip,
    required this.onPressed,
    this.leads = false,
  }) : assert((icon == null) != (picture == null));

  /// A Material icon, or else a [picture] of the size of one.
  final IconData? icon;
  final Widget? picture;
  final String tooltip;
  final VoidCallback onPressed;
  final bool leads;

  @override
  Widget build(BuildContext context) => Padding(
    padding: leads
        ? const EdgeInsetsDirectional.only(end: rowGap)
        : const EdgeInsetsDirectional.only(start: rowGap),
    child: RowButton(
      // The size and ink of an icon of the row, not the smaller one a
      // button gives its icons.
      label: IconTheme.merge(
        data: IconThemeData(
          size: 24,
          color: LowEndColors.of(context).onPressFill,
        ),
        child: picture ?? Icon(icon),
      ),
      tooltip: tooltip,
      onPressed: onPressed,
    ),
  );
}
