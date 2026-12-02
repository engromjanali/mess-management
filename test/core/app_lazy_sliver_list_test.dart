import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/core/widgets/app_lazy_sliver_list.dart';

void main() {
  for (final (name, size, columns) in [('phone', const Size(400, 800), 1), ('desktop', const Size(1600, 900), 2)]) {
    testWidgets('opens a long list in batches and builds only nearby rows ($name)', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      final built = <int>{};
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LayoutBuilder(
              builder: (context, viewport) => CustomScrollView(
                controller: controller,
                slivers: [
                  AppLazySliverList(
                    width: viewport.maxWidth,
                    twoColumns: true,
                    itemCount: 10000,
                    itemBuilder: (context, i) {
                      built.add(i);
                      return SizedBox(height: 100, child: Text('item $i'));
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(built.length, lessThan(AppLazySliverList.batch));
      expect(tester.getTopLeft(find.text('item 1')).dy == tester.getTopLeft(find.text('item 0')).dy, columns == 2);
      final opened = controller.position.maxScrollExtent;

      // The far end of what is open: a jump there can't reach beyond the first batch.
      controller.jumpTo(opened);
      await tester.pumpAndSettle();
      expect(built.reduce((a, b) => a > b ? a : b), lessThan(AppLazySliverList.batch * 2));
      // Reaching the end opens the next batch.
      expect(controller.position.maxScrollExtent, greaterThan(opened));
      expect(tester.takeException(), isNull);
    });
  }
}
