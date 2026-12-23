import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/features/learning_environment/presentation/learning_scope_controller.dart';
import 'package:app_learning_language/features/profile/domain/learning_calendar_repository.dart';
import 'package:app_learning_language/features/profile/domain/profile_repository.dart';
import 'package:app_learning_language/features/profile/presentation/pages/profile_page.dart';
import 'package:app_learning_language/features/profile/presentation/pages/theme_settings_page.dart';
import 'package:app_learning_language/features/profile/presentation/profile_providers.dart';
import 'package:app_learning_language/features/notifications/presentation/notification_preferences_providers.dart';
import 'package:app_learning_language/features/notifications/presentation/notification_preferences_section.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

ProfileScope? _currentScope(WidgetRef ref) {
  final auth = ref.watch(authSessionControllerProvider);
  final session = auth.session;
  if (session == null ||
      !auth.canAccessLearningAt(ref.read(authClockProvider)())) {
    return null;
  }
  return ProfileScope(session.accountId, session.sessionId);
}

bool _sameScope(WidgetRef ref, ProfileScope scope) {
  final current = ref.read(authSessionControllerProvider).session;
  return current?.accountId == scope.accountId &&
      current?.sessionId == scope.sessionId;
}

void _notice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class LocalProfilePage extends ConsumerWidget {
  const LocalProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = _currentScope(ref);
    final learning = ref.watch(learningScopeControllerProvider);
    if (scope == null ||
        learning.accountId != scope.accountId ||
        learning.sessionId != scope.sessionId ||
        learning.active == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final profile = ref.watch(privateProfileProvider(scope));
    return profile.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(title: const Text('Hồ sơ')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Không thể tải hồ sơ từ Backend.'),
              TextButton(
                onPressed: () => ref.invalidate(privateProfileProvider(scope)),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      ),
      data: (value) => ProfilePage(
        languageCode: learning.active!.language,
        runtimeProfile: value,
        onSwitchEnvironment: (_) => context.go('/__local/switch-language'),
        onHome: () => context.go('/__local/home'),
        onLearning: () => context.go('/__local/library'),
        onCommunity: () => _notice(context, 'Cộng đồng chưa khả dụng.'),
        onCamera: () => context.go('/__local/camera'),
        onThemeSettings: () => context.push('/__local/profile/settings'),
        onAccountSettings: () => context.push('/__local/profile/settings'),
        onNotifications: () => _notice(context, 'Thông báo chưa khả dụng.'),
        onAgeDeclaration: () => _declareAge(context, ref, scope, value),
        onLogout: () async {
          await ref
              .read(authSessionControllerProvider.notifier)
              .logout(allDevices: false);
          if (context.mounted) context.go('/login');
        },
      ),
    );
  }

  Future<void> _declareAge(
    BuildContext context,
    WidgetRef ref,
    ProfileScope scope,
    PrivateProfile profile,
  ) async {
    final declaration = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Khai báo độ tuổi'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, 'DECLARED_ADULT'),
            child: const Text('Tôi đã đủ 18 tuổi'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, 'UNDER_18'),
            child: const Text('Tôi chưa đủ 18 tuổi'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
        ],
      ),
    );
    if (declaration == null || !_sameScope(ref, scope)) return;
    try {
      await ref
          .read(profileRepositoryProvider)
          .declareAge(profile.version, declaration);
      if (!context.mounted || !_sameScope(ref, scope)) return;
      ref.invalidate(privateProfileProvider(scope));
      _notice(
        context,
        'Đã ghi nhận khai báo. Quyền Cộng đồng không tự thay đổi.',
      );
    } catch (_) {
      if (context.mounted && _sameScope(ref, scope)) {
        _notice(
          context,
          'Chưa ghi nhận khai báo. Vui lòng tải lại hồ sơ rồi thử lại.',
        );
        ref.invalidate(privateProfileProvider(scope));
      }
    }
  }
}

class LocalProfileSettingsPage extends ConsumerWidget {
  const LocalProfileSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = _currentScope(ref);
    if (scope == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final calendar = ref.watch(learningCalendarProvider(scope));
    return ThemeSettingsPage(
      onBack: () =>
          context.canPop() ? context.pop() : context.go('/__local/profile'),
      notificationSection: NotificationPreferencesSection(
        scope: NotificationPreferencesScope(scope.accountId, scope.sessionId),
      ),
      timezoneSection: Card(
        child: calendar.when(
          loading: () => const ListTile(
            title: Text('Múi giờ học tập'),
            trailing: CircularProgressIndicator(),
          ),
          error: (error, _) => ListTile(
            title: const Text('Múi giờ học tập'),
            subtitle: Text(
              error is BackendApiException &&
                      error.code == 'CALENDAR_NOT_INITIALIZED'
                  ? 'Tạo môi trường học tập trước khi đổi múi giờ.'
                  : 'Không thể tải từ Backend.',
            ),
            trailing: TextButton(
              onPressed: () => ref.invalidate(learningCalendarProvider(scope)),
              child: const Text('Thử lại'),
            ),
          ),
          data: (value) => ListTile(
            title: const Text('Múi giờ học tập'),
            subtitle: Text(
              value.pendingZone == null
                  ? value.currentZone
                  : '${value.currentZone} → ${value.pendingZone} (đến ${value.transitionEndsAt!.toIso8601String()} UTC)',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: value.pendingZone == null
                ? () => _changeTimezone(context, ref, scope, value)
                : null,
          ),
        ),
      ),
    );
  }

  Future<void> _changeTimezone(
    BuildContext context,
    WidgetRef ref,
    ProfileScope scope,
    LearningCalendar calendar,
  ) async {
    final controller = TextEditingController(text: calendar.currentZone);
    try {
      final zone = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Đổi múi giờ học tập'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Múi giờ IANA'),
            autocorrect: false,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      );
      if (zone == null ||
          zone == calendar.currentZone ||
          !_sameScope(ref, scope)) {
        return;
      }
      try {
        await ref
            .read(learningCalendarRepositoryProvider)
            .changeTimezone(zone, calendar.version);
        if (!context.mounted || !_sameScope(ref, scope)) return;
        ref.invalidate(learningCalendarProvider(scope));
        _notice(
          context,
          'Đã nhận yêu cầu. Múi giờ cũ giữ đến ranh giới ngày học.',
        );
      } catch (error) {
        if (context.mounted && _sameScope(ref, scope)) {
          ref.invalidate(learningCalendarProvider(scope));
          final code = error is BackendApiException ? error.code : null;
          _notice(context, switch (code) {
            'ZONE_INVALID' => 'Múi giờ IANA không hợp lệ.',
            'CALENDAR_CONFLICT' =>
              'Lịch đã thay đổi. Tải lại trước khi thử lại.',
            'TIMEZONE_TRANSITION_PENDING' => 'Đang chờ chuyển tiếp múi giờ.',
            'CALENDAR_NOT_INITIALIZED' => 'Tạo môi trường học tập trước.',
            _ => 'Không thể đổi múi giờ. Vui lòng tải lại.',
          });
        }
      }
    } finally {
      controller.dispose();
    }
  }
}
