import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/components/app_bottom_navigation.dart';
import 'package:app_learning_language/features/home/presentation/preview/home_preview_fixtures.dart';
import 'package:app_learning_language/features/home/presentation/widgets/home_widgets.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.data,
    required this.onSwitchEnvironment,
    required this.onCameraOpen,
    required this.onReviewTap,
    required this.onCommunityOpen,
    required this.onLearningOpen,
    required this.onProfileOpen,
    required this.onNotificationsOpen,
  });

  final HomePreviewData data;
  final VoidCallback onSwitchEnvironment;
  final VoidCallback onCameraOpen;
  final VoidCallback onReviewTap;
  final VoidCallback onCommunityOpen;
  final VoidCallback onLearningOpen;
  final VoidCallback onProfileOpen;
  final VoidCallback onNotificationsOpen;

  bool get _isChinese => data.variant == HomeLanguageVariant.chinese;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HomeHeader(
                      data: data,
                      strings: strings,
                      isChinese: _isChinese,
                      onLanguageTap: onSwitchEnvironment,
                      onNotificationsTap: onNotificationsOpen,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    LearningMetrics(data: data, strings: strings),
                    const SizedBox(height: AppSpacing.sm),
                    CameraHero(
                      languageCode: data.languageCode,
                      strings: strings,
                      isChinese: _isChinese,
                      onTap: onCameraOpen,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    DailyGoalCard(data: data, strings: strings),
                    const SizedBox(height: AppSpacing.sm),
                    ReviewCard(
                      data: data,
                      strings: strings,
                      isChinese: _isChinese,
                      onTap: onReviewTap,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    CommunityCards(
                      data: data,
                      strings: strings,
                      onLeagueTap: () =>
                          _showPending(context, strings.homeLeaguePending),
                      onCommunityTap: onCommunityOpen,
                    ),
                  ],
                ),
              ),
            ),
            AppBottomNavigation(
              selectedTab: AppBottomTab.home,
              onHome: () {},
              onLearning: onLearningOpen,
              onCamera: onCameraOpen,
              onCommunity: onCommunityOpen,
              onProfile: onProfileOpen,
            ),
          ],
        ),
      ),
    );
  }

  void _showPending(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}
