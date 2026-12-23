import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/networking/backend_api_client.dart';
import '../../auth/presentation/auth_session_controller.dart';
import '../domain/notification_preferences_repository.dart';
import 'notification_preferences_providers.dart';

/// D12 local Settings addition. The existing Notifications Preview is separate.
class NotificationPreferencesSection extends ConsumerStatefulWidget {
  const NotificationPreferencesSection({super.key, required this.scope});

  final NotificationPreferencesScope scope;

  @override
  ConsumerState<NotificationPreferencesSection> createState() =>
      _NotificationPreferencesSectionState();
}

class _NotificationPreferencesSectionState
    extends ConsumerState<NotificationPreferencesSection> {
  bool _busy = false;

  bool _currentScope() {
    final auth = ref.read(authSessionControllerProvider);
    final session = auth.session;
    return session?.accountId == widget.scope.accountId &&
        session?.sessionId == widget.scope.sessionId &&
        auth.canAccessLearningAt(ref.read(authClockProvider)());
  }

  Future<void> _change(
    NotificationPreferences current, {
    bool? learningEnabled,
    bool? communityEnabled,
  }) async {
    if (_busy || !_currentScope()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(notificationPreferencesRepositoryProvider)
          .update(
            expectedVersion: current.version,
            learningEnabled: learningEnabled,
            communityEnabled: communityEnabled,
          );
      if (!mounted || !_currentScope()) return;
      ref.invalidate(notificationPreferencesProvider(widget.scope));
    } on BackendApiException catch (error) {
      if (!mounted || !_currentScope()) return;
      if (error.kind == BackendFailureKind.unauthenticated) {
        await ref
            .read(authSessionControllerProvider.notifier)
            .invalidateProtectedSession(
              accountId: widget.scope.accountId,
              sessionId: widget.scope.sessionId,
            );
      } else {
        ref.invalidate(notificationPreferencesProvider(widget.scope));
        _notice(
          error.kind == BackendFailureKind.preconditionFailed
              ? 'Cài đặt đã thay đổi. Tải lại trước khi thử tiếp.'
              : error.outcomeUnknown
              ? 'Chưa xác định kết quả. Tải lại cài đặt trước khi thao tác.'
              : 'Không thể cập nhật cài đặt thông báo.',
        );
      }
    } catch (_) {
      if (mounted && _currentScope()) {
        ref.invalidate(notificationPreferencesProvider(widget.scope));
        _notice('Không thể cập nhật cài đặt thông báo.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final preferences = ref.watch(
      notificationPreferencesProvider(widget.scope),
    );
    return preferences.when(
      loading: () => const Card(
        child: ListTile(
          title: Text('Thông báo tùy chọn'),
          trailing: CircularProgressIndicator(),
        ),
      ),
      error: (_, _) => Card(
        child: ListTile(
          title: const Text('Không thể tải cài đặt thông báo.'),
          trailing: TextButton(
            onPressed: () =>
                ref.invalidate(notificationPreferencesProvider(widget.scope)),
            child: const Text('Thử lại'),
          ),
        ),
      ),
      data: (value) => NotificationPreferencesControls(
        value: value,
        busy: _busy,
        onLearningChanged: (enabled) =>
            _change(value, learningEnabled: enabled),
        onCommunityChanged: (enabled) =>
            _change(value, communityEnabled: enabled),
      ),
    );
  }
}

class NotificationPreferencesControls extends StatelessWidget {
  const NotificationPreferencesControls({
    super.key,
    required this.value,
    required this.busy,
    required this.onLearningChanged,
    required this.onCommunityChanged,
  });

  final NotificationPreferences value;
  final bool busy;
  final ValueChanged<bool> onLearningChanged;
  final ValueChanged<bool> onCommunityChanged;

  @override
  Widget build(BuildContext context) => Card(
    child: Column(
      children: [
        SwitchListTile(
          title: const Text('Nhắc học'),
          value: value.learningEnabled,
          onChanged: busy ? null : onLearningChanged,
        ),
        const Divider(height: 1),
        SwitchListTile(
          title: const Text('Cộng đồng'),
          value: value.communityEnabled,
          onChanged: busy ? null : onCommunityChanged,
        ),
      ],
    ),
  );
}
