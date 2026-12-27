import 'package:material_ui/material_ui.dart';

import '../app/style.dart';
import '../app/theme.dart';

/// A titled group of lines (Settings, the example songs): its title, announced
/// as a heading, then its lines.
///
/// Plain, the title is in the ivory of the text over a thin line of the
/// accent that fades into the ground, like the line over the tabs; it
/// replaced a full-width band of the accent (27 November 2026).
///
/// [grouped], as Android's own settings do: the title in the accent, and each
/// line on its own block of a raised surface, the blocks a hair apart and
/// rounded at the two ends of the group. The title may be left out where the
/// page already says it (the player's own songs).
class SectionGroup extends StatelessWidget {
  const SectionGroup({
    super.key,
    this.title,
    required this.children,
    this.grouped = false,
  }) : assert(grouped || title != null);

  final String? title;
  final List<Widget> children;
  final bool grouped;

  /// How far a grouped section's blocks stand in from the screen's edges.
  static const margin = 12.0;

  /// The gap between two lines of a grouped section.
  static const gap = 2.0;

  /// The corners inside a grouped section, between two of its lines.
  static const innerRadius = 4.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = LowEndColors.of(context).pressFill;
    if (grouped) return _grouped(theme, accent);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title!, style: theme.textTheme.titleMedium),
                const SizedBox(height: 6),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [accent, accent.withValues(alpha: 0)],
                    ),
                  ),
                  child: const SizedBox(height: 1),
                ),
              ],
            ),
          ),
        ),
        ...children,
      ],
    );
  }

  Widget _grouped(ThemeData theme, Color accent) {
    final last = children.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title case final title?)
          Semantics(
            header: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              child: Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        for (final (i, child) in children.indexed)
          GroupBlock(first: i == 0, last: i == last, child: child),
      ],
    );
  }
}

/// One line of a grouped [SectionGroup] on its block, for a list that builds
/// only the lines in sight.
class GroupBlock extends StatelessWidget {
  const GroupBlock({
    super.key,
    required this.first,
    required this.last,
    required this.child,
  });

  final bool first;
  final bool last;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const outer = Radius.circular(LowEndShape.radius);
    const inner = Radius.circular(SectionGroup.innerRadius);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        SectionGroup.margin,
        0,
        SectionGroup.margin,
        last ? 0 : SectionGroup.gap,
      ),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: first ? outer : inner,
            bottom: last ? outer : inner,
          ),
        ),
        // The lines keep their words clear of the rounded edge, but closer
        // than on the bare ground: the block is already inset.
        child: ListTileTheme.merge(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          child: child,
        ),
      ),
    );
  }
}
