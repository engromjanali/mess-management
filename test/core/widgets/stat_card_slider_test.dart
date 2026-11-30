import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/core/widgets/stat_card_slider.dart';

void main() {
  testWidgets('StatRowScrollArrows are enabled right after first layout, before any scroll', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(500, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = ScrollController();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StatRowScrollArrows(controller: controller, strideBuilder: (viewport) => 200),
            SizedBox(
              height: 150,
              child: StatCardSlider(
                controller: controller,
                overlayArrows: false,
                maxCardWidth: 200,
                itemCount: 20,
                itemBuilder: (context, index) => ColoredBox(color: Colors.primaries[index % Colors.primaries.length]),
              ),
            ),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final enabledStates = tester.widgetList<InkWell>(find.byType(InkWell)).map((w) => w.onTap != null).toList();
    expect(enabledStates, [false, true], reason: 'back disabled at offset 0, forward enabled because the row can scroll');

    // Sliding to the far end flips the states without any further code change.
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    final enabledStatesAtEnd = tester.widgetList<InkWell>(find.byType(InkWell)).map((w) => w.onTap != null).toList();
    expect(enabledStatesAtEnd, [true, false]);
  });
}
