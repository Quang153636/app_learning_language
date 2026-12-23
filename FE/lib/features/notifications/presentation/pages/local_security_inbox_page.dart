import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design_system/tokens/app_spacing.dart';
import '../../../../core/design_system/tokens/app_typography.dart';
import '../../../../core/networking/backend_api_client.dart';
import '../../../../core/networking/backend_api_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/auth_session_controller.dart';
import '../../data/notification_inbox_repository.dart';

typedef _SessionScope = ({String accountId, String sessionId});

_SessionScope? _scope(AuthState state) {
  if (!state.canAccessLearningAt(DateTime.now())) return null;
  final session = state.session;
  return session == null
      ? null
      : (accountId: session.accountId, sessionId: session.sessionId);
}

final _repository = Provider.autoDispose
    .family<NotificationInboxRepository, _SessionScope>((ref, scope) {
      final store = ref.watch(sessionStoreProvider);
      return NotificationInboxRepository(
        BackendApiClient(
          config: ref.watch(backendTransportConfigProvider),
          httpClient: ref.watch(backendHttpClientProvider),
          readSessionToken: () async {
            if (_scope(ref.read(authSessionControllerProvider)) != scope) {
              return null;
            }
            final token = await store.readToken();
            if (!ref.mounted ||
                _scope(ref.read(authSessionControllerProvider)) != scope) {
              return null;
            }
            return token;
          },
        ),
      );
    });

class LocalSecurityInboxPage extends ConsumerWidget {
  const LocalSecurityInboxPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = _scope(ref.watch(authSessionControllerProvider));
    if (scope == null) return const SizedBox.shrink();
    return _Inbox(key: ValueKey(scope), scope: scope);
  }
}

class _Inbox extends ConsumerStatefulWidget {
  const _Inbox({super.key, required this.scope});
  final _SessionScope scope;

  @override
  ConsumerState<_Inbox> createState() => _InboxState();
}

class _InboxState extends ConsumerState<_Inbox> {
  bool _unread = false;
  bool _busy = true;
  String? _error;
  bool _requiresSignIn = false;
  InboxPage? _page;
  int? _count;

  bool get _current =>
      mounted &&
      _scope(ref.read(authSessionControllerProvider)) == widget.scope;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_current) _load();
    });
  }

  Future<void> _load({bool append = false}) => _run((repo) async {
    await _refresh(repo, append: append);
  });

  Future<void> _refresh(
    NotificationInboxRepository repo, {
    bool append = false,
  }) async {
    final previous = append ? _page : null;
    final next = await repo.list(unread: _unread, cursor: previous?.cursor);
    final count = await repo.unreadCount();
    if (!_current) return;
    setState(() {
      _page = (
        items: [
          ...?previous?.items,
          ...next.items.where(
            (item) =>
                !(previous?.items.any((old) => old.id == item.id) ?? false),
          ),
        ],
        watermark: previous?.watermark ?? next.watermark,
        cursor: next.cursor,
      );
      _count = count;
    });
  }

  Future<void> _run(
    Future<void> Function(NotificationInboxRepository) action, {
    bool password = false,
  }) async {
    if (!_current) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action(ref.read(_repository(widget.scope)));
    } on BackendApiException catch (error) {
      if (!_current) return;
      if (error.kind == BackendFailureKind.unauthenticated) {
        await ref
            .read(authSessionControllerProvider.notifier)
            .invalidateProtectedSession(
              accountId: widget.scope.accountId,
              sessionId: widget.scope.sessionId,
            );
        return;
      }
      final unknown =
          password &&
          (error.outcomeUnknown ||
              {
                BackendFailureKind.invalidResponse,
                BackendFailureKind.serverError,
              }.contains(error.kind));
      setState(() {
        _requiresSignIn = unknown;
        _error = unknown
            ? 'Chưa xác định kết quả. Hãy đăng xuất rồi đăng nhập để kiểm tra.'
            : error.code == 'RATE_LIMITED'
            ? 'Thao tác quá nhiều lần. Vui lòng đợi trước khi thử lại.'
            : error.code == 'DEPENDENCY_UNAVAILABLE'
            ? 'Tạm thời chưa kiểm tra được mật khẩu mới.'
            : password
            ? 'Chưa đổi được mật khẩu. Hãy kiểm tra mật khẩu hiện tại và mật khẩu mới.'
            : 'Chưa tải hoặc cập nhật được thông báo.';
      });
    } finally {
      if (_current) setState(() => _busy = false);
    }
  }

  Future<void> _open(SecurityNotice item) => _run((repo) async {
    await repo.markRead(item.id);
    if (!mounted || !_current) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Hoạt động bảo mật'),
        content: const Text(
          'Gần đây có hoạt động liên quan đến bảo mật tài khoản của bạn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
    if (_current) await _refresh(repo);
  });

  Future<void> _password() async {
    final values = await showDialog<({String current, String next})>(
      context: context,
      builder: (_) => const _PasswordDialog(),
    );
    if (values == null || !_current || _requiresSignIn) return;
    await _run((repo) async {
      await repo.changePassword(values.current, values.next);
      if (!mounted || !_current) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Đã đổi mật khẩu.')));
    }, password: true);
    if (_current && _error == null) await _load();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(_repository(widget.scope));
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final page = _page;
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.homeNotifications, style: AppTypography.cardTitle),
        actions: [
          IconButton(
            tooltip: 'Đăng xuất',
            icon: const Icon(Icons.logout),
            onPressed: _busy
                ? null
                : () => ref
                      .read(authSessionControllerProvider.notifier)
                      .logout(allDevices: false),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Wrap(
              spacing: AppSpacing.xxs,
              children: [
                for (final unread in [false, true])
                  ChoiceChip(
                    label: Text(
                      unread
                          ? (_count == null
                                ? 'Chưa đọc'
                                : strings.notificationUnread(_count!))
                          : strings.notificationAll,
                    ),
                    selected: _unread == unread,
                    selectedColor: scheme.primary,
                    checkmarkColor: scheme.onPrimary,
                    labelStyle: AppTypography.label.copyWith(
                      color: _unread == unread
                          ? scheme.onPrimary
                          : scheme.onSurface,
                    ),
                    shape: const StadiumBorder(),
                    onSelected: _busy
                        ? null
                        : (_) {
                            setState(() {
                              _unread = unread;
                              _page = null;
                            });
                            _load();
                          },
                  ),
              ],
            ),
            Wrap(
              children: [
                TextButton(
                  onPressed: _busy || page == null || _count == 0
                      ? null
                      : () => _run((repo) async {
                          await repo.markAll(page.watermark);
                          if (_current) await _refresh(repo);
                        }),
                  child: Text(strings.notificationMarkAllRead),
                ),
                TextButton(
                  onPressed: _busy || _requiresSignIn ? null : _password,
                  child: const Text('Đổi mật khẩu'),
                ),
                IconButton(
                  onPressed: _busy || _requiresSignIn ? null : () => _load(),
                  tooltip: 'Làm mới thông báo',
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_error case final error?)
              Text(error, style: TextStyle(color: scheme.error)),
            if (!_busy && _error == null && page?.items.isEmpty == true)
              Text(strings.notificationEmpty),
            for (final item in page?.items ?? <SecurityNotice>[])
              Card(
                child: ListTile(
                  leading: Icon(
                    item.unread
                        ? Icons.mark_email_unread_outlined
                        : Icons.shield_outlined,
                  ),
                  title: const Text('Hoạt động bảo mật'),
                  subtitle: Text(
                    MaterialLocalizations.of(context)
                        .formatFullDate(item.createdAt.toLocal()),
                  ),
                  onTap: _busy || _requiresSignIn ? null : () => _open(item),
                ),
              ),
            if (page?.cursor != null)
              TextButton(
                onPressed: _busy ? null : () => _load(append: true),
                child: const Text('Tải thêm'),
              ),
          ],
        ),
      ),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog();
  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _current = TextEditingController();
  final _next = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Đổi mật khẩu'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _current,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(labelText: 'Mật khẩu hiện tại'),
          onChanged: (_) => setState(() {}),
        ),
        TextField(
          controller: _next,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(labelText: 'Mật khẩu mới'),
          onChanged: (_) => setState(() {}),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: _current.text.isEmpty || _next.text.isEmpty
            ? null
            : () {
                final values = (current: _current.text, next: _next.text);
                _current.clear();
                _next.clear();
                Navigator.pop(context, values);
              },
        child: const Text('Đổi mật khẩu'),
      ),
    ],
  );
}
