import 'package:mess_pilot/config/route/app_router.dart';
import 'package:mess_pilot/config/util/dimensions.dart';
import 'package:mess_pilot/config/util/styles.dart';
import 'package:mess_pilot/core/extensions/context_extensions.dart';
import 'package:mess_pilot/core/extensions/overly_extensions.dart';
import 'package:mess_pilot/core/widgets/app_logo.dart';
import 'package:mess_pilot/features/splash/presentation/bloc/splash_bloc.dart';
import 'package:mess_pilot/features/splash/presentation/widgets/app_gate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class AppFooter extends StatelessWidget {
  const AppFooter({this.onAndroidInstall, this.onAppleInstall, super.key});

  final VoidCallback? onAndroidInstall;
  final VoidCallback? onAppleInstall;

  static const Color _backgroundColor = Color(0xFF343536);
  static const Color _textColor = Color(0xFFFFFFFF);
  static const Color _mutedTextColor = Color(0xFFB8B8B8);
  static const Color _dividerColor = Color(0xFF5A5A5A);

  @override
  Widget build(BuildContext context) {
    final config = context.watch<SplashBloc>().state.maybeWhen(loaded: (config) => config, orElse: () => null);
    final androidUrl = _storeUri(config?.androidStoreUrl ?? '');
    final iosUrl = _storeUri(config?.iosStoreUrl ?? '');

    return ColoredBox(
      color: _backgroundColor,
      child: Column(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Dimensions.webMaxWidth),
              child: Padding(
                padding: const EdgeInsets.all(Dimensions.paddingSizeExtraLarge32),
                // Width from MediaQuery, not LayoutBuilder: hosts like
                // SliverFillRemaining ask for the child's intrinsic height,
                // which a LayoutBuilder can't provide.
                child: Builder(
                  builder: (context) {
                    final available = (MediaQuery.sizeOf(context).width < Dimensions.webMaxWidth ? MediaQuery.sizeOf(context).width : Dimensions.webMaxWidth) -
                        Dimensions.paddingSizeExtraLarge32 * 2;
                    final columns = available >= 1000 ? 5 : available >= 480 ? 2 : 1;
                    final itemWidth = (available - (Dimensions.spaceLarge * (columns - 1))) / columns;

                    return Wrap(
                      spacing: Dimensions.spaceLarge,
                      runSpacing: Dimensions.spaceLarge,
                      children: [
                        SizedBox(width: itemWidth, child: const _FooterBrand()),
                        SizedBox(
                          width: itemWidth,
                          child: _FooterSection(
                            title: context.local.uiExplore,
                            links: [
                              _FooterLink(label: context.local.home, route: AppRoutes.home),
                              _FooterLink(label: context.local.meals, route: AppRoutes.meals),
                              _FooterLink(label: context.local.deposits, route: AppRoutes.deposits),
                              _FooterLink(label: context.local.shareYourOpinions, route: AppRoutes.opinions),
                              _FooterLink(label: context.local.feedbackTitle, route: AppRoutes.feedback),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: _FooterSection(
                            title: context.local.uiManagement,
                            links: [
                              _FooterLink(label: context.local.fund, route: AppRoutes.funds),
                              _FooterLink(label: context.local.uiCosts, route: AppRoutes.costs),
                              _FooterLink(label: context.local.notices, route: AppRoutes.notices),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: itemWidth,
                          child: _FooterSection(
                            title: context.local.uiAccount,
                            links: [
                              _FooterLink(label: context.local.profile, route: AppRoutes.profile),
                              _FooterLink(label: context.local.settings, route: AppRoutes.settings),
                            ],
                          ),
                        ),
                        SizedBox(width: itemWidth, child: _AppInstallSection(onAndroidInstall: onAndroidInstall ?? (androidUrl == null ? null : () => openStore(androidUrl)), onAppleInstall: onAppleInstall ?? (iosUrl == null ? null : () => openStore(iosUrl)))),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: _dividerColor),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeLarge, vertical: Dimensions.paddingSizeDefault),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Dimensions.paddingSizeDefault,
              runSpacing: Dimensions.paddingSizeExtraSmall,
              children: [
                Text(
                  context.local.uiCopyright(DateTime.now().year),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.sfProRoundedRegular.copyWith(color: _mutedTextColor, fontSize: Dimensions.fontSizeSmall),
                ),
                _FooterBottomLink(label: context.local.privacyPolicy, route: AppRoutes.privacyPolicy),
                _FooterBottomLink(label: context.local.termsAndConditions, route: AppRoutes.termsAndConditions),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Uri? _storeUri(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty ? uri : null;
  }
}

class _FooterBrand extends StatelessWidget {
  const _FooterBrand();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: AppFooter._textColor.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
              child: AppLogo(size: 44, borderRadius: BorderRadius.circular(Dimensions.radiusDefault)),
            ),
            const SizedBox(width: Dimensions.paddingSizeDefault),
            Expanded(
              child: Text('Mess Pilot', maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(color: AppFooter._textColor, fontSize: Dimensions.fontSizeExtraLarge)),
            ),
          ],
        ),
        const SizedBox(height: Dimensions.paddingSizeDefault),
        Text(
          context.local.uiSimpleTransparentMessManagementForEveryMember,
          style: AppTextStyles.sfProRoundedRegular.copyWith(color: AppFooter._mutedTextColor, fontSize: Dimensions.fontSizeDefault, height: 1.5),
        ),
      ],
    );
  }
}

class _FooterSection extends StatelessWidget {
  const _FooterSection({required this.title, required this.links});

  final String title;
  final List<_FooterLink> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(color: AppFooter._textColor, fontSize: Dimensions.fontSizeDefault)),
        const SizedBox(height: Dimensions.paddingSizeSmall),
        for (final link in links)
          TextButton(
            onPressed: () => context.go(link.route),
            style: TextButton.styleFrom(foregroundColor: AppFooter._mutedTextColor, padding: EdgeInsets.zero, minimumSize: const Size(0, Dimensions.buttonHeight), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: Text(link.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
    );
  }
}

class _FooterBottomLink extends StatelessWidget {
  const _FooterBottomLink({required this.label, required this.route});

  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => context.go(route),
      style: TextButton.styleFrom(
        foregroundColor: AppFooter._mutedTextColor,
        padding: EdgeInsets.zero,
        minimumSize: const Size(0, Dimensions.buttonHeight),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(fontSize: Dimensions.fontSizeSmall)),
    );
  }
}

class _FooterLink {
  const _FooterLink({required this.label, required this.route});

  final String label;
  final String route;
}

class _AppInstallSection extends StatelessWidget {
  const _AppInstallSection({required this.onAndroidInstall, required this.onAppleInstall});

  final VoidCallback? onAndroidInstall;
  final VoidCallback? onAppleInstall;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.local.uiGetTheApp, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedBold.copyWith(color: AppFooter._textColor, fontSize: Dimensions.fontSizeDefault)),
        const SizedBox(height: Dimensions.paddingSizeDefault),
        _StoreButton(icon: Icons.android_rounded, caption: context.local.uiGetItOn, title: 'Google Play', onTap: onAndroidInstall ?? () => _showComingSoon(context, 'Android')),
        const SizedBox(height: Dimensions.paddingSizeSmall),
        _StoreButton(icon: Icons.apple, caption: context.local.uiDownloadOnThe, title: 'App Store', onTap: onAppleInstall ?? () => _showComingSoon(context, 'iOS')),
      ],
    );
  }

  void _showComingSoon(BuildContext context, String platform) {
    context.showInfoSnackBar(context.local.platformAppComingSoon(platform));
  }
}

class _StoreButton extends StatelessWidget {
  const _StoreButton({required this.icon, required this.caption, required this.title, required this.onTap});

  final IconData icon;
  final String caption;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(Dimensions.radiusDefault);
    return Material(
      color: const Color(0xFF17181D),
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minWidth: 160),
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
          decoration: BoxDecoration(borderRadius: radius, border: Border.all(color: AppFooter._dividerColor)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppFooter._textColor, size: Dimensions.iconSizeLarge),
              const SizedBox(width: Dimensions.paddingSizeSmall),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedRegular.copyWith(color: AppFooter._textColor, fontSize: Dimensions.fontSizeExtraSmall)),
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTextStyles.sfProRoundedSemiBold.copyWith(color: AppFooter._textColor, fontSize: Dimensions.fontSizeDefault)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
