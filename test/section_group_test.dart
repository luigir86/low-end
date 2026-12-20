import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/app/theme.dart';
import 'package:low_end/widgets/section_group.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a section title is a heading in the text colour, no band', (
    tester,
  ) async {
    final theme = LowEndTheme.dark;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: SectionGroup(title: 'Blues', children: [Text('Mr. P.C.')]),
        ),
      ),
    );
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('Blues')),
      matchesSemantics(label: 'Blues', isHeader: true),
    );
    handle.dispose();
    // The title is not painted on a fill of the accent any more.
    final fill = LowEndColors.of(tester.element(find.text('Blues'))).activeFill;
    expect(
      find.ancestor(
        of: find.text('Blues'),
        matching: find.byWidgetPredicate(
          (w) => w is Container && w.color == fill,
        ),
      ),
      findsNothing,
    );
    expect(tester.widget<Text>(find.text('Blues')).style?.color, isNot(fill));
    expect(find.text('Mr. P.C.'), findsOneWidget);
  });

  testWidgets('a grouped section puts each line on its own rounded block', (
    tester,
  ) async {
    final theme = LowEndTheme.dark;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: SectionGroup(
            title: 'Generale',
            grouped: true,
            children: [Text('Lingua'), Text('Diapason'), Text('Ottave')],
          ),
        ),
      ),
    );
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('Generale')),
      matchesSemantics(label: 'Generale', isHeader: true),
    );
    handle.dispose();
    // The title in the accent, readable on the ground.
    final accent = LowEndColors.of(tester.element(find.text('Generale')))
        .activeFill;
    expect(tester.widget<Text>(find.text('Generale')).style?.color, accent);

    BorderRadius corners(String line) {
      final block = tester.widget<Material>(
        find
            .ancestor(of: find.text(line), matching: find.byType(Material))
            .first,
      );
      expect(block.color, theme.colorScheme.surfaceContainerHighest);
      return (block.shape! as RoundedRectangleBorder).borderRadius
          as BorderRadius;
    }

    // Round at the two ends of the group, nearly square between lines.
    expect(corners('Lingua').topLeft.x, greaterThan(SectionGroup.innerRadius));
    expect(corners('Lingua').bottomLeft.x, SectionGroup.innerRadius);
    expect(corners('Diapason').topLeft.x, SectionGroup.innerRadius);
    expect(corners('Diapason').bottomLeft.x, SectionGroup.innerRadius);
    expect(corners('Ottave').topLeft.x, SectionGroup.innerRadius);
    expect(
      corners('Ottave').bottomLeft.x,
      greaterThan(SectionGroup.innerRadius),
    );
    // A hair of ground between two blocks.
    final gap =
        tester.getTopLeft(find.text('Diapason')).dy -
        tester.getBottomLeft(find.text('Lingua')).dy;
    expect(gap, greaterThanOrEqualTo(SectionGroup.gap));
  });

  test('the title of a page is a title, not the smallest text', () {
    final theme = LowEndTheme.dark;
    final title = theme.appBarTheme.titleTextStyle!;
    expect(title.fontSize, theme.textTheme.titleLarge!.fontSize);
    expect(title.fontSize, greaterThan(theme.textTheme.bodyLarge!.fontSize!));
  });

  test('a switch that is on shows a tick on its thumb', () {
    final icon = LowEndTheme.dark.switchTheme.thumbIcon!;
    expect(icon.resolve({WidgetState.selected})?.icon, Icons.check);
    expect(icon.resolve({}), isNull);
  });
}
