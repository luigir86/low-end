import 'package:flutter_test/flutter_test.dart';
import 'package:low_end/widgets/selected.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('builds again only when the selection changes', (tester) async {
    final value = ValueNotifier(0);
    addTearDown(value.dispose);
    var builds = 0;
    Widget selected(ValueNotifier<int> on) => Selected<bool>(
      listenable: on,
      select: () => on.value.isEven,
      builder: (context) {
        builds++;
        return const SizedBox();
      },
    );
    await tester.pumpWidget(selected(value));
    expect(builds, 1);
    value.value = 2; // Still even.
    await tester.pump();
    expect(builds, 1);
    value.value = 3;
    await tester.pump();
    expect(builds, 2);

    // A new listenable: the old one is let go, the new one heard.
    final other = ValueNotifier(1);
    addTearDown(other.dispose);
    await tester.pumpWidget(selected(other));
    expect(builds, 3);
    value.value = 4;
    await tester.pump();
    expect(builds, 3);
    other.value = 2;
    await tester.pump();
    expect(builds, 4);
  });
}
