import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/core/role/role_cubit.dart';
import 'package:mess_pilot/features/auth/domain/entities/user_entity.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_event.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:mess_pilot/features/home/presentation/widgets/web_profile_drawer.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';

class _Auth extends Bloc<AuthEvent, AuthState> implements AuthBloc {
  _Auth() : super(AuthState.authenticated(UserEntity(id: '1', email: 'user@example.com', name: 'User', activeMessId: 1, role: 'manager')));

  @override
  Future<void> refreshProfile() async {}
}

void main() {
  testWidgets('Each category of the drawer is a title above one card holding all its entries', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = _Auth();
    addTearDown(auth.close);
    final role = RoleCubit(auth);
    addTearDown(role.close);
    await tester.pumpWidget(MultiBlocProvider(
      providers: [BlocProvider<AuthBloc>.value(value: auth), BlocProvider<RoleCubit>.value(value: role)],
      child: MaterialApp(theme: AppTheme.light, localizationsDelegates: appLocalizationsDelegates, supportedLocales: AppLocalizations.supportedLocales, home: const Scaffold(body: WebProfileDrawer())),
    ));
    await tester.pumpAndSettle();

    final cards = find.byWidgetPredicate((w) => w is Material && w.shape is RoundedRectangleBorder && w.clipBehavior == Clip.antiAlias);
    // Account, mess, community, support and legal.
    expect(cards, findsNWidgets(5));
    for (final (title, entries) in [('Edit profile', 4), ('Notices', 2), ('Privacy policy', 2)]) {
      final card = find.ancestor(of: find.text(title), matching: cards);
      expect(card, findsOneWidget, reason: title);
      expect(find.descendant(of: card, matching: find.byType(ListTile)), findsNWidgets(entries), reason: title);
    }
  });
}
