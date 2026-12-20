import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// D1-only local landing state. Learning data/routes start in D2.
class LocalSessionPage extends ConsumerWidget {
  const LocalSessionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.localSessionTitle,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(strings.localSessionDescription),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton(
                    onPressed: () => ref
                        .read(authSessionControllerProvider.notifier)
                        .logout(allDevices: false),
                    child: Text(strings.localSessionLogout),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    onPressed: () => ref
                        .read(authSessionControllerProvider.notifier)
                        .logout(allDevices: true),
                    child: Text(strings.localSessionLogoutAll),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LocalReconnectPage extends ConsumerWidget {
  const LocalReconnectPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.localReconnectTitle,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(strings.localReconnectDescription),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton(
                    onPressed: () => ref
                        .read(authSessionControllerProvider.notifier)
                        .restore(),
                    child: Text(strings.localReconnectRetry),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
