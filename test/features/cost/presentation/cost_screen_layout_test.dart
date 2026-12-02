import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mess_pilot/config/theme/app_theme.dart';
import 'package:mess_pilot/config/util/result.dart';
import 'package:mess_pilot/core/di/injection.dart';
import 'package:mess_pilot/core/role/role_cubit.dart';
import 'package:mess_pilot/features/auth/domain/entities/user_entity.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_event.dart';
import 'package:mess_pilot/features/auth/presentation/bloc/auth_state.dart';
import 'package:mess_pilot/features/cost/domain/entities/cost_entity.dart';
import 'package:mess_pilot/features/cost/domain/repositories/cost_repository.dart';
import 'package:mess_pilot/features/cost/domain/usecases/cost_usecases.dart';
import 'package:mess_pilot/features/cost/presentation/bloc/cost_bloc.dart';
import 'package:mess_pilot/features/cost/presentation/screens/cost_screen.dart';
import 'package:mess_pilot/features/cost/presentation/widgets/cost_tile.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/localization/localization_bloc.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/theme/theme_bloc.dart';
import 'package:mess_pilot/features/settings/presentation/bloc/theme/theme_event.dart';
import 'package:mess_pilot/features/splash/domain/entities/config_entity.dart';
import 'package:mess_pilot/features/splash/presentation/bloc/splash_bloc.dart';
import 'package:mess_pilot/l10n/gen/app_localizations.dart';
import 'package:mess_pilot/l10n/app_localization_delegates.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class _AuthBloc extends Bloc<AuthEvent, AuthState> implements AuthBloc {
  _AuthBloc()
      : super(AuthState.authenticated(
          const UserEntity(id: '1', email: 'm@example.com', name: 'Manager', activeMessId: 3, role: 'manager'),
        )) {
    on<AuthEvent>((event, emit) {});
  }
  @override
  Future<void> refreshProfile() async {}
}

class _ThemeBloc extends Bloc<ThemeEvent, ThemeState> implements ThemeBloc {
  _ThemeBloc() : super(const ThemeState.system()) {
    on<ThemeEvent>((event, emit) {});
  }
}

class _LocalizationBloc extends Bloc<LocalizationEvent, LocalizationState> implements LocalizationBloc {
  _LocalizationBloc() : super(const LocalizationState.initial(Locale('en'))) {
    on<LocalizationEvent>((event, emit) {});
  }
}

class _SplashBloc extends Bloc<SplashEvent, SplashState> implements SplashBloc {
  _SplashBloc() : super(const SplashState.loaded(ConfigEntity(latestVersion: '1.0.0', minimumVersion: '1.0.0'))) {
    on<SplashEvent>((event, emit) {});
  }
}

class _LongRepo extends _Repo {
  @override
  Future<Result<CostSeasonEntity>> getCosts(CostFilter filter) async => Result.success(
        data: CostSeasonEntity(
          summary: const CostSummaryEntity(total: 20000, entries: 200, items: 200),
          seasonName: 'Season 1',
          costs: [for (var i = 0; i < 200; i++) CostEntity(id: '$i', personId: '13', personName: 'Raihan', date: DateTime(2026, 11), items: const [CostItemEntity(product: 'Rice', price: 100)])],
        ),
      );
}

class _Repo implements CostRepository {
  static const _members = [CostMemberEntity(id: '13', name: 'Raihan'), CostMemberEntity(id: '14', name: 'Abir')];

  @override
  Future<Result<List<CostMemberEntity>>> getMembers() async => Result.success(data: _members);

  @override
  Future<Result<CostSeasonEntity>> getCosts(CostFilter filter) async => Result.success(
        data: CostSeasonEntity(
          summary: const CostSummaryEntity(total: 500, entries: 1, items: 2),
          seasonName: 'Season 1',
          costs: [
            CostEntity(
              id: '1',
              personId: '13',
              personName: 'Raihan',
              date: DateTime(2026, 11),
              items: const [CostItemEntity(product: 'Rice', price: 300), CostItemEntity(product: 'Oil', price: 200)],
            ),
          ],
        ),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

void main() {
  testWidgets('cost screen with a short list and the desktop footer lays out without intrinsic crash', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1600, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _Repo();
    final auth = _AuthBloc();
    final role = RoleCubit(auth);
    getIt.registerFactory<CostBloc>(() => CostBloc(GetCostMembersUseCase(repo), GetCostsUseCase(repo), AddCostUseCase(repo), UpdateCostUseCase(repo), DeleteCostUseCase(repo)));
    addTearDown(getIt.reset);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<RoleCubit>.value(value: role),
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<ThemeBloc>.value(value: _ThemeBloc()),
          BlocProvider<LocalizationBloc>.value(value: _LocalizationBloc()),
          BlocProvider<SplashBloc>.value(value: _SplashBloc()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const CostScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('scrolling the cost list does not rebuild the tiles already on screen', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 850);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _LongRepo();
    final auth = _AuthBloc();
    final role = RoleCubit(auth);
    getIt.registerFactory<CostBloc>(() => CostBloc(GetCostMembersUseCase(repo), GetCostsUseCase(repo), AddCostUseCase(repo), UpdateCostUseCase(repo), DeleteCostUseCase(repo)));
    addTearDown(getIt.reset);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<RoleCubit>.value(value: role),
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<ThemeBloc>.value(value: _ThemeBloc()),
          BlocProvider<LocalizationBloc>.value(value: _LocalizationBloc()),
          BlocProvider<SplashBloc>.value(value: _SplashBloc()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const CostScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first).position;
    position.jumpTo(600);
    await tester.pumpAndSettle();

    var rebuilds = 0;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is CostTile) rebuilds++;
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    for (var frame = 1; frame <= 20; frame++) {
      position.jumpTo(600.0 + frame * 5);
      await tester.pump(const Duration(milliseconds: 16));
    }
    debugOnRebuildDirtyWidget = null;

    // Only tiles scrolling into range are built; before, all of them were, on every frame.
    expect(rebuilds, lessThan(10));

    // Rows reached by a jump (the scrollbar handle) are visible in the very first frame.
    position.jumpTo(6000);
    await tester.pump();
    expect(find.byType(CostTile), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
