import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/config/theme/custom_theme_colors.dart';
import 'package:mess_pilot/core/widgets/app_dialog.dart';

void main() {
  const tones = {AppDialogTone.danger: AppStatus.error, AppDialogTone.success: AppStatus.success, AppDialogTone.warning: AppStatus.warning, AppDialogTone.info: AppStatus.info};

  testWidgets('Dialog badge and action button use the central status color', (tester) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      final colors = theme.extension<CustomThemeColors>()!;
      for (final MapEntry(key: tone, value: status) in tones.entries) {
        final expected = colors.statusColor(status);
        await tester.pumpWidget(MaterialApp(
          key: ValueKey('${theme.brightness} $tone'),
          theme: theme,
          home: Scaffold(body: AppDialog(title: 'Title', icon: Icons.star, tone: tone, actions: [
            AppDialogAction(label: 'Cancel', style: AppDialogActionStyle.secondary, onPressed: (_) {}),
            AppDialogAction(label: 'OK', icon: Icons.check, onPressed: (_) {}),
          ])),
        ));
        await tester.pumpAndSettle();
        expect(tester.widget<Icon>(find.byIcon(Icons.star)).color, expected);
        final fills = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox)).map((box) => box.decoration).whereType<BoxDecoration>().map((d) => d.color);
        expect(fills, contains(expected));
        expect(IconTheme.of(tester.element(find.byIcon(Icons.check))).color, colors.onColor(expected));
      }
      expect(colors.onColor(colors.warningColor), isNot(Colors.white));
    }
  });
}
