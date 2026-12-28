import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app/style.dart';

/// One line of a [showChoiceMenu]: the [title], and under it a [subtitle]
/// in the muted ink ("Like Autumn Leaves", the strings of an instrument); a
/// [leading] picture before them, as the note figures of the metronome. A
/// [section] different from the line before opens a new section of the
/// menu under that heading ("Jazz"); a [divided] line has a rule above it,
/// without a heading.
class Choice<T> {
  const Choice({
    required this.value,
    required this.title,
    this.subtitle,
    this.leading,
    this.leadingWidth = 24,
    this.section,
    this.divided = false,
    this.short,
  });

  final T value;
  final String title;
  final String? subtitle;
  final Widget? leading;

  /// How wide [leading] is, to know how tall the menu will be.
  final double leadingWidth;
  final String? section;
  final bool divided;

  /// What the field shows once this line is chosen, when the [title] is too
  /// long for it ("Scientific" for "Scientific (default)").
  final String? short;
}

/// The one menu of the app, for every short list of choices: the
/// instrument of the tuner, what fills the beat, the chord and the
/// progression, the reference A and the in-tune zone in the settings.
///
/// It opens under the control that [anchor] is the context of (over it,
/// upwards, when the control is in the lower half of the screen and the
/// menu fits above it, so that it does not cover the tabs), starting at its edge and at least as wide as
/// it, with the round corners and the
/// raised surface of the theme (`popupMenuTheme`). Every line is at least
/// 48 dp high, and the [selected] one is marked the same way as in the
/// lists of the sheets: its words in the accent and a tick at the end, so
/// that the choice is not told by colour alone (WCAG 1.4.1). A list longer
/// than the screen, as the thirty-one reference A's, opens scrolled to the
/// [selected] line, in the middle, so that it is seen at once with its
/// neighbours around it. Returns the value chosen, or null when the menu is
/// closed without a choice.
Future<T?> showChoiceMenu<T>({
  required BuildContext anchor,
  required List<Choice<T>> choices,
  required T? selected,
}) {
  final box = anchor.findRenderObject()! as RenderBox;
  final overlay = Overlay.of(anchor).context.findRenderObject()! as RenderBox;
  final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
  final field = topLeft & box.size;
  final padding = MediaQuery.paddingOf(anchor);
  final tall = _menuHeight(anchor, choices, math.max(field.width, 320));
  // A field in the lower half of the screen (the rows under the dials)
  // opens its menu upwards, over the dial, when the whole menu fits there,
  // so that it does not cover the tabs; one higher up, or a menu too long
  // for the room above, opens under it and moves up as far as it must.
  // Its bottom edge is then the bottom of the menu, its top edge otherwise
  // the top.
  final room = field.top - padding.top - 8;
  // Upwards, 8 dp clear of the field, so that its name on the border shows,
  // and with as much again kept in case the words take a little more room.
  const gap = 8.0;
  final upwards =
      field.center.dy > overlay.size.height / 2 && tall + 2 * gap <= room;
  final top = upwards
      ? math.max(field.top - tall - 2 * gap, padding.top + 8)
      : field.bottom;
  final position = RelativeRect.fromLTRB(
    field.left,
    top,
    overlay.size.width - field.right,
    overlay.size.height - top,
  );
  return showMenu<T>(
    context: anchor,
    position: position,
    // No `initialValue`: it would paint the chosen line with a square grey
    // band, already told by its accent and tick; and the menu clips its
    // lines to its round corners.
    clipBehavior: Clip.antiAlias,
    constraints: BoxConstraints(
      minWidth: field.width,
      maxWidth: math.max(field.width, 320),
      // Upwards, never over the field nor down to the tabs.
      maxHeight: upwards ? field.top - gap - top : double.infinity,
    ),
    items: [
      for (final (i, c) in choices.indexed) ...[
        if (c.section != null &&
            (i == 0 || choices[i - 1].section != c.section)) ...[
          if (i > 0) const PopupMenuDivider(),
          _SectionHeading<T>(c.section!),
        ] else if (c.divided && i > 0)
          const PopupMenuDivider(),
        PopupMenuItem<T>(
          value: c.value,
          child: _ChoiceLine(choice: c, selected: c.value == selected),
        ),
      ],
    ],
  );
}

class _ChoiceLine<T> extends StatefulWidget {
  const _ChoiceLine({required this.choice, required this.selected});

  final Choice<T> choice;
  final bool selected;

  @override
  State<_ChoiceLine<T>> createState() => _ChoiceLineState<T>();
}

class _ChoiceLineState<T> extends State<_ChoiceLine<T>> {
  @override
  void initState() {
    super.initState();
    // The chosen line brings itself to the middle of the menu as it opens,
    // at once: the menu is laid out at its full height from its first frame
    // (it only unfolds over it), and a short menu does not move.
    if (widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Scrollable.ensureVisible(context, alignment: 0.5);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final choice = widget.choice;
    final selected = widget.selected;
    final subtitle = choice.subtitle;
    return Semantics(
      selected: selected,
      child: Container(
        decoration: selected
            ? BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(LowEndShape.fieldRadius),
              )
            : null,
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        child: Row(
          children: [
            if (choice.leading != null) ...[
              // On the accent the icon takes the same dark ink as the text and
              // the tick (NoteIcon reads the text colour, StyleIcon the icon
              // theme's).
              if (selected)
                IconTheme.merge(
                  data: IconThemeData(color: scheme.onPrimaryContainer),
                  child: DefaultTextStyle.merge(
                    style: TextStyle(color: scheme.onPrimaryContainer),
                    child: choice.leading!,
                  ),
                )
              else
                choice.leading!,
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    choice.title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: selected
                          ? scheme.onPrimaryContainer
                          : scheme.onSurface,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: selected
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            // Its room kept on every line, so that the words line up.
            SizedBox(
              width: 36,
              child: selected
                  ? Icon(Icons.check, color: scheme.onPrimaryContainer)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

/// The heading of a section of the menu, in the small muted capitals of a
/// Material 3 list subheader; it cannot be chosen.
class _SectionHeading<T> extends PopupMenuEntry<T> {
  const _SectionHeading(this.text);

  final String text;

  @override
  double get height => 32;

  @override
  bool represents(T? value) => false;

  @override
  State<_SectionHeading<T>> createState() => _SectionHeadingState<T>();
}

class _SectionHeadingState<T> extends State<_SectionHeading<T>> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Container(
        height: widget.height,
        alignment: AlignmentDirectional.bottomStart,
        padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 4),
        child: Text(
          widget.text,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// One line of a sheet's list (the tempo shortcuts, the time signatures)
/// that marks the [selected] one as [showChoiceMenu] does: the same rounded
/// band of the accent container, its words and tick in the ink on it, and
/// a margin so that the band does not touch the edges of the sheet.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final Widget title;
  final Widget? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: ListTile(
        title: title,
        subtitle: subtitle,
        selected: selected,
        selectedColor: scheme.onPrimaryContainer,
        selectedTileColor: scheme.primaryContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LowEndShape.fieldRadius),
        ),
        trailing: selected ? const Icon(Icons.check) : null,
        onTap: onTap,
      ),
    );
  }
}

/// About how tall the menu of [choices] will be at [width]: each line as
/// its words are laid out (at least 48 dp), the headings and the rules
/// between the sections, and the menu's own 8 dp above and below.
double _menuHeight<T>(
  BuildContext context,
  List<Choice<T>> choices,
  double width,
) {
  final theme = Theme.of(context);
  final scaler = MediaQuery.textScalerOf(context);
  double high(String text, TextStyle? style, double room) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: math.max(1, room));
    final height = painter.height;
    painter.dispose();
    return height;
  }

  var tall = 16.0;
  for (final (i, c) in choices.indexed) {
    // The line's padding (12 + 8 on each side), the tick's room and the
    // picture before the words.
    final room =
        width - 40 - 36 - (c.leading == null ? 0 : c.leadingWidth + 12);
    var line = 8 + high(c.title, theme.textTheme.bodyLarge, room);
    if (c.subtitle case final subtitle?) {
      line += high(subtitle, theme.textTheme.bodySmall, room);
    }
    tall += math.max(kMinInteractiveDimension, line);
    if (c.section != null && (i == 0 || choices[i - 1].section != c.section)) {
      tall += 32 + (i > 0 ? 16 : 0);
    } else if (c.divided && i > 0) {
      tall += 16;
    }
  }
  return tall;
}
