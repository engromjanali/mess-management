import 'package:mess_pilot/core/widgets/app_state_view.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/widgets/app_loader.dart';
import 'package:mess_pilot/features/splash/domain/entities/config_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mess_pilot/features/splash/presentation/bloc/splash_bloc.dart';
import 'package:mess_pilot/features/splash/presentation/widgets/app_gate.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isOpening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<SplashBloc>().state.maybeWhen(loaded: _openApp, orElse: () {});
    });
  }

  Future<void> _openApp(ConfigEntity config) async {
    if (_isOpening) return;
    _isOpening = true;
    if (!mounted) return;
    await openApp(context, config);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.customThemeColors;
    return BlocConsumer<SplashBloc, SplashState>(
      listener: (context, state) {
        state.when(
          loading: () {},
          // Maintenance, forced / optional update, then home or login.
          loaded: _openApp,
          error: (error) {
            context.showErrorSnackBar(error);
          },
        );
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: colors.backgroundColor,
          body: Center(
            child: state.maybeWhen(
              error: (message) => AppErrorState(error: message, onRetry: () => context.read<SplashBloc>().add(const SplashEvent.getConfig())),
              orElse: () => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLoader(size: 132),
                  const SizedBox(height: 24),
                  Text('Mess Pilot', style: AppTextStyles.sfProRoundedBold.copyWith(color: colors.textPrimaryColor, fontSize: 28)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
