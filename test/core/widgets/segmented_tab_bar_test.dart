import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/core/widgets/segmented_tab_bar.dart';

void main() {
  testWidgets('A tapped tab of a scrolling tab bar is brought to the middle', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var selected = 3; // Delta
    final labels = ['Alpha', 'Bravo', 'Charlie', 'Delta', 'Echo', 'Foxtrot', 'Golf', 'Hotel'];
    await tester.pumpWidget(StatefulBuilder(
      builder: (context, setState) => MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SegmentedTabBar<int>(
            tabs: [for (var i = 0; i < labels.length; i++) PillTab(value: i, label: labels[i])],
            selected: selected,
            onChanged: (value) => setState(() => selected = value),
          ),
        ),
      ),
    ));
    final scroll = find.byType(SingleChildScrollView);
    ScrollPosition position() => tester.widget<SingleChildScrollView>(scroll).controller!.position;
    double middleOf(String label) => tester.getRect(find.text(label)).center.dx;

    // A tab chosen by the screen is brought to the middle.
    await tester.pumpAndSettle();
    expect((middleOf('Delta') - 180).abs(), lessThan(40));

    // A tapped tab is too.
    await tester.tap(find.text('Echo'));
    await tester.pumpAndSettle();
    expect(selected, 4);
    expect((middleOf('Echo') - 180).abs(), lessThan(40));

    // The last tab stops at the end of the bar, the first at its start.
    await tester.tap(find.text('Foxtrot'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Golf'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hotel'));
    await tester.pumpAndSettle();
    expect(position().pixels, position().maxScrollExtent);
    await tester.drag(scroll, const Offset(2000, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bravo'));
    await tester.pumpAndSettle();
    expect(selected, 1);
    expect(position().pixels, lessThan(position().maxScrollExtent));
  });
}
