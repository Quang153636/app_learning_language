import 'package:app_learning_language/app/router/app_router.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/app/theme/app_theme_mode.dart';
import 'package:app_learning_language/core/design_system/theme/app_theme.dart';
import 'package:app_learning_language/core/networking/backend_api_provider.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LingoLensApp extends ConsumerStatefulWidget {
  const LingoLensApp({super.key});

  @override
  ConsumerState<LingoLensApp> createState() => _LingoLensAppState();
}

class _LingoLensAppState extends ConsumerState<LingoLensApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      const previewEnabled = bool.fromEnvironment(
        'LINGOLENS_ENABLE_UI_PREVIEW',
      );
      if (mounted &&
          ref.read(localIdentityRuntimeProvider) &&
          ref.read(localBackendStartupIssueProvider) == null &&
          !previewEnabled) {
        ref.read(authSessionControllerProvider.notifier).restore();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      locale: const Locale('vi'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(appThemeModeProvider),
      themeAnimationDuration: Duration.zero,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
