import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/features/season_summary/presentation/bloc/season_summary_state.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_detail_section.dart';
import 'package:mess_pilot/features/season_summary/presentation/widgets/summary_include_picker.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(theme: AppTheme.light, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, home: Scaffold(body: child));

void main() {
  testWidgets('the include picker starts with everything unticked and returns what was ticked (phone: bottom sheet)', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Set<SummarySection>? result;
    await tester.pumpWidget(
      _host(
        Builder(builder: (context) => TextButton(onPressed: () async => result = await SummaryIncludePicker.show(context), child: const Text('open'))),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.widgetList<CheckboxListTile>(find.byType(CheckboxListTile)).map((c) => c.value), [false, false, false]);

    await tester.tap(find.text('Deposits'));
    await tester.pump();
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    expect(result, {SummarySection.deposits});
  });

  testWidgets('the include picker is a dialog on desktop', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_host(Builder(builder: (context) => TextButton(onPressed: () => SummaryIncludePicker.show(context), child: const Text('open')))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('records show ten at a time with a Load more button', (tester) async {
    tester.view.physicalSize = const Size(400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _host(
        SingleChildScrollView(
          child: SummaryDetailSection<int>(
            title: 'Meals',
            icon: Icons.restaurant_rounded,
            detail: SummaryDetail<int>(status: SummaryLoadStatus.loaded, items: List.generate(25, (i) => i)),
            onOpen: () {},
            itemBuilder: (context, item) => Text('row $item'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Meals'));
    await tester.pumpAndSettle();
    expect(find.textContaining('row '), findsNWidgets(10));

    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();
    expect(find.textContaining('row '), findsNWidgets(20));

    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();
    expect(find.textContaining('row '), findsNWidgets(25));
    expect(find.text('Load more'), findsNothing);
  });
}
