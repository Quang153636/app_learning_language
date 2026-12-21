import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';

import '../../../../core/networking/backend_api_client.dart';
import '../../../auth/presentation/auth_session_controller.dart';
import '../../../learning_environment/presentation/learning_scope_controller.dart';
import '../../../learning_environment/presentation/pages/local_learning_pages.dart';
import '../../domain/library_repository.dart';
import '../../domain/pronunciation_repository.dart';
import '../../data/local_pronunciation_playback.dart';
import '../library_providers.dart';
import '../library_error_message.dart';
import '../pronunciation_flow.dart';
import '../pronunciation_providers.dart';
import 'vocabulary_library_page.dart';

LibraryScope? currentLibraryScope(WidgetRef ref) {
  final auth = ref.watch(authSessionControllerProvider);
  final learning = ref.watch(learningScopeControllerProvider);
  final session = auth.session;
  final active = learning.active;
  final context = learning.contextVersion;
  if (session == null ||
      !auth.canAccessLearningAt(ref.read(authClockProvider)()) ||
      learning.phase != LearningPhase.ready ||
      active == null ||
      context == null ||
      learning.accountId != session.accountId ||
      learning.sessionId != session.sessionId) {
    return null;
  }
  return LibraryScope(session.accountId, session.sessionId, active.id, context);
}

class LocalLibraryPage extends ConsumerStatefulWidget {
  const LocalLibraryPage({super.key});
  @override
  ConsumerState<LocalLibraryPage> createState() => _LocalLibraryPageState();
}

class _LocalLibraryPageState extends ConsumerState<LocalLibraryPage> {
  LibraryQuery query = const LibraryQuery();
  int filter = 0;
  Timer? _searchTimer;
  LibraryScope? _extraScope;
  LibraryQuery? _extraQuery;
  List<LibraryItem> _extra = [];
  String? _nextCursor;
  bool _hasMore = false;
  bool _loadingMore = false;
  bool _mutating = false;
  String? _selectedCollectionId;
  String? _mutationError;
  LibraryScope? _renderScope;
  final Map<String, PronunciationFlow> _audioFlows = {};
  Map<String, int> _visibleAudioVersions = {};
  LocalPronunciationPlayback? _audioPlayback;

  String _audioKey(LibraryItem item) => '${item.id}:${item.contentVersion}';

  void _clearAudio() {
    for (final flow in _audioFlows.values) {
      flow.dispose();
    }
    _audioFlows.clear();
    _visibleAudioVersions = {};
  }

  void _stopAudioOnNavigation() {
    if (_audioPlayback case final playback?) unawaited(playback.stop());
  }

  void _syncAudio(LibraryScope scope, List<LibraryItem> items) {
    if (!_stillCurrent(scope)) return;
    final keys = items.map(_audioKey).toSet();
    for (final key in _audioFlows.keys.toList()) {
      if (!keys.contains(key)) _audioFlows.remove(key)?.dispose();
    }
    for (final item in items) {
      final key = _audioKey(item);
      if (_audioFlows.containsKey(key)) continue;
      final playback = _audioPlayback ??= LocalPronunciationPlayback();
      final flow = PronunciationFlow(
        ref.read(pronunciationRepositoryProvider),
        playback,
        target: PronunciationTarget.item(item.id, item.contentVersion),
        contextVersion: scope.contextVersion,
        stillCurrent: () =>
            _stillCurrent(scope) &&
            _visibleAudioVersions[item.id] == item.contentVersion,
      );
      _audioFlows[key] = flow;
      flow.addListener(() {
        if (_stillCurrent(scope) && mounted) setState(() {});
      });
      unawaited(
        flow.load().then((_) async {
          final error = flow.value.error;
          if (error != null && _stillCurrent(scope)) {
            await _handleError(scope, error);
          }
        }),
      );
    }
  }

  Future<void> _onAudio(LibraryScope scope, LibraryItem item) async {
    final flow = _audioFlows[_audioKey(item)];
    if (flow == null || !_stillCurrent(scope)) return;
    final status = flow.value.availability?.status;
    if (status == AudioStatus.unavailable) {
      final strings = AppLocalizations.of(context);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.localPronunciationConfirmTitle),
          content: Text(strings.localPronunciationConfirmBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.localChooseCancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(strings.localPronunciationConfirmAction),
            ),
          ],
        ),
      );
      if (confirmed != true || !_stillCurrent(scope)) return;
      await flow.request();
    } else if (status == AudioStatus.available) {
      await flow.play();
    }
    if (!_stillCurrent(scope)) return;
    final error = flow.value.error;
    if (error != null) await _handleError(scope, error, mutation: true);
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _clearAudio();
    if (_audioPlayback case final playback?) unawaited(playback.dispose());
    super.dispose();
  }

  void _changeQuery(LibraryQuery next) {
    setState(() {
      query = next;
      _extra = [];
      _nextCursor = null;
      _hasMore = false;
      _extraScope = null;
      _extraQuery = null;
      _mutationError = null;
    });
  }

  bool _stillCurrent(LibraryScope scope) {
    final auth = ref.read(authSessionControllerProvider);
    final learning = ref.read(learningScopeControllerProvider);
    return mounted &&
        auth.canAccessLearningAt(ref.read(authClockProvider)()) &&
        auth.session?.accountId == scope.accountId &&
        auth.session?.sessionId == scope.sessionId &&
        learning.phase == LearningPhase.ready &&
        learning.active?.id == scope.environmentId &&
        learning.contextVersion == scope.contextVersion;
  }

  Future<void> _loadMore(LibraryScope scope, String cursor) async {
    if (_loadingMore) return;
    final originQuery = query;
    setState(() => _loadingMore = true);
    try {
      final result = await ref
          .read(libraryRepositoryProvider)
          .browse(
            scope.environmentId,
            scope.contextVersion,
            LibraryQuery(
              search: originQuery.search,
              sort: originQuery.sort,
              collectionId: originQuery.collectionId,
              status: originQuery.status,
              reviewDue: originQuery.reviewDue,
              limit: originQuery.limit,
              cursor: cursor,
            ),
          );
      if (!_stillCurrent(scope) || query != originQuery) return;
      setState(() {
        _extraScope = scope;
        _extraQuery = originQuery;
        _extra = [..._extra, ...result.items];
        _nextCursor = result.nextCursor;
        _hasMore = result.hasMore;
      });
    } catch (error) {
      if (!_stillCurrent(scope)) return;
      await _handleError(scope, error);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _handleError(
    LibraryScope scope,
    Object error, {
    bool mutation = false,
  }) async {
    if (error is BackendApiException &&
        error.kind == BackendFailureKind.unauthenticated) {
      await ref
          .read(authSessionControllerProvider.notifier)
          .invalidateProtectedSession(
            accountId: scope.accountId,
            sessionId: scope.sessionId,
          );
      return;
    }
    if (!_stillCurrent(scope)) return;
    setState(
      () => _mutationError = (mutation
          ? libraryMutationErrorMessage
          : libraryErrorMessage)(error, AppLocalizations.of(context)),
    );
  }

  Future<void> _mutate(
    LibraryScope scope,
    Future<void> Function(LibraryRepository) operation,
  ) async {
    if (_mutating || !_stillCurrent(scope)) return;
    setState(() {
      _mutating = true;
      _mutationError = null;
    });
    try {
      await operation(ref.read(libraryRepositoryProvider));
      if (!_stillCurrent(scope)) return;
      ref.invalidate(libraryCollectionsProvider(scope));
      ref.invalidate(libraryPageProvider((scope, query)));
      setState(() {
        _extra = [];
        _nextCursor = null;
        _hasMore = false;
      });
    } catch (error) {
      if (_stillCurrent(scope)) {
        await _handleError(scope, error, mutation: true);
      }
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  Future<String?> _askName({String? initial}) async {
    final controller = TextEditingController(text: initial);
    final strings = AppLocalizations.of(context);
    try {
      return await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            initial == null
                ? strings.localLibraryCreateCollection
                : strings.localLibraryRenameCollection,
          ),
          content: TextField(
            controller: controller,
            maxLength: 60,
            autofocus: true,
            decoration: InputDecoration(
              labelText: strings.localLibraryCollectionName,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(strings.localChooseCancel),
            ),
            TextButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isNotEmpty) Navigator.pop(dialogContext, name);
              },
              child: Text(strings.localLibrarySave),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _deleteCollection(
    LibraryScope scope,
    LibraryCollection group,
  ) async {
    if (_mutating || !_stillCurrent(scope)) return;
    final strings = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.localDeleteCollection),
        content: Text(strings.localDeleteCollectionConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.localChooseCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.localDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !_stillCurrent(scope)) return;
    setState(() {
      _mutating = true;
      _mutationError = null;
    });
    try {
      await ref
          .read(libraryDeletionRepositoryProvider)
          .deleteCollection(
            collectionId: group.id,
            contextVersion: scope.contextVersion,
            etag: group.etag,
          );
      if (!_stillCurrent(scope)) return;
      ref.invalidate(libraryCollectionsProvider);
      ref.invalidate(libraryPageProvider);
      unawaited(
        ref.read(learningScopeControllerProvider.notifier).refreshProgress(),
      );
      setState(() {
        if (_selectedCollectionId == group.id) {
          _selectedCollectionId = null;
          query = LibraryQuery(
            search: query.search,
            sort: query.sort,
            status: query.status,
          );
        }
        _extra = [];
        _nextCursor = null;
        _hasMore = false;
      });
    } catch (error) {
      if (_stillCurrent(scope)) {
        ref.invalidate(libraryCollectionsProvider);
        ref.invalidate(libraryPageProvider);
        await _handleError(scope, error, mutation: true);
      }
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = currentLibraryScope(ref);
    final learning = ref.watch(learningScopeControllerProvider);
    if (scope == null) {
      if (_renderScope != null) {
        _clearAudio();
        _renderScope = null;
      }
      return const LocalLearningGatePage();
    }
    if (_renderScope != scope) {
      _searchTimer?.cancel();
      _clearAudio();
      _renderScope = scope;
      query = const LibraryQuery();
      filter = 0;
      _selectedCollectionId = null;
      _extra = [];
      _extraScope = null;
      _extraQuery = null;
      _nextCursor = null;
      _hasMore = false;
      _mutationError = null;
    }
    final page = ref.watch(libraryPageProvider((scope, query)));
    final groups = ref.watch(libraryCollectionsProvider(scope));
    final pageData = page.asData?.value;
    final groupData = groups.asData?.value;
    final hasError = page.hasError || groups.hasError;
    final pageError = switch (page) {
      AsyncError(:final error) => error,
      _ => null,
    };
    final groupError = switch (groups) {
      AsyncError(:final error) => error,
      _ => null,
    };
    final isLoading = page.isLoading || groups.isLoading;
    final items = [
      ...?pageData?.items,
      if (_extraScope == scope && _extraQuery == query) ..._extra,
    ];
    _visibleAudioVersions = {
      for (final item in items) item.id: item.contentVersion,
    };
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _syncAudio(scope, items),
    );
    final hasMore = _extraScope == scope && _extraQuery == query
        ? _hasMore
        : (pageData?.hasMore ?? false);
    final cursor = _extraScope == scope && _extraQuery == query
        ? _nextCursor
        : pageData?.nextCursor;
    final progress = learning.progress;
    final runtime = LibraryRuntimeView(
      total: progress?.vocabularyTotal ?? 0,
      review: progress?.needsReviewCount ?? 0,
      learned: progress?.masteredCount ?? 0,
      collections:
          groupData
              ?.map((c) => LibraryDisplayCollection(c.id, c.name, c.itemCount))
              .toList() ??
          const [],
      words: items
          .map(
            (item) => LibraryDisplayWord(
              item.id,
              item.term ?? '',
              item.meaningVi ?? '',
              item.readingText,
              null,
              switch (item.status) {
                LibraryStatus.needsReview => LibraryWordStatus.review,
                LibraryStatus.mastered => LibraryWordStatus.learned,
                _ => LibraryWordStatus.learning,
              },
              audioStatus: _audioFlows[_audioKey(item)]?.value.busy == true
                  ? null
                  : _audioFlows[_audioKey(item)]?.value.availability?.status,
            ),
          )
          .toList(),
      loading: isLoading || _loadingMore || _mutating,
      error: hasError || _mutationError != null,
      errorMessage:
          _mutationError ??
          (pageError != null
              ? libraryErrorMessage(pageError, AppLocalizations.of(context))
              : groupError != null
              ? libraryErrorMessage(groupError, AppLocalizations.of(context))
              : null),
      hasMore: hasMore && !_loadingMore,
      selectedCollectionId: _selectedCollectionId,
      sortOldest: query.sort == LibrarySort.oldest,
      onSearch: (value) {
        _searchTimer?.cancel();
        _searchTimer = Timer(const Duration(milliseconds: 300), () {
          if (mounted) {
            _changeQuery(
              LibraryQuery(
                search: value,
                sort: query.sort,
                collectionId: query.collectionId,
                status: query.status,
              ),
            );
          }
        });
      },
      onFilter: (value) {
        filter = value;
        _changeQuery(
          LibraryQuery(
            search: query.search,
            sort: query.sort,
            collectionId: query.collectionId,
            status: switch (value) {
              1 => LibraryStatus.needsReview,
              2 => LibraryStatus.mastered,
              _ => null,
            },
          ),
        );
      },
      onSort: (oldest) => _changeQuery(
        LibraryQuery(
          search: query.search,
          sort: oldest ? LibrarySort.oldest : LibrarySort.newest,
          collectionId: query.collectionId,
          status: query.status,
        ),
      ),
      onCollection: (id) {
        final selected = _selectedCollectionId == id ? null : id;
        _selectedCollectionId = selected;
        _changeQuery(
          LibraryQuery(
            search: query.search,
            sort: query.sort,
            status: query.status,
            collectionId: selected,
          ),
        );
      },
      onAudio: (id) {
        final item = items.where((candidate) => candidate.id == id).firstOrNull;
        if (item != null) unawaited(_onAudio(scope, item));
      },
      onWord: (id) {
        _stopAudioOnNavigation();
        context.push('/__local/vocabulary/$id');
      },
      onCreateCollection: () async {
        final name = await _askName();
        if (name != null && _stillCurrent(scope)) {
          await _mutate(scope, (repo) async {
            await repo.createCollection(
              scope.environmentId,
              scope.contextVersion,
              name,
            );
          });
        }
      },
      onRenameCollection: (id) async {
        final group = groupData?.where((c) => c.id == id).firstOrNull;
        if (group == null) return;
        final name = await _askName(initial: group.name);
        if (name != null && _stillCurrent(scope)) {
          await _mutate(scope, (repo) async {
            await repo.renameCollection(
              id,
              scope.contextVersion,
              name,
              group.etag,
            );
          });
        }
      },
      onDeleteCollection: (id) {
        final group = groupData?.where((c) => c.id == id).firstOrNull;
        if (group != null) unawaited(_deleteCollection(scope, group));
      },
      onRetry: () {
        setState(() => _mutationError = null);
        ref.invalidate(libraryPageProvider((scope, query)));
        ref.invalidate(libraryCollectionsProvider(scope));
      },
      onNextPage: () {
        if (cursor != null) _loadMore(scope, cursor);
      },
    );
    return VocabularyLibraryPage(
      key: ValueKey(
        '${scope.accountId}:${scope.sessionId}:${scope.environmentId}:${scope.contextVersion}',
      ),
      languageCode: learning.active!.language,
      runtime: runtime,
      onFlashcard: () {
        _stopAudioOnNavigation();
        context.push(
          _selectedCollectionId == null
              ? '/__local/flashcard'
              : '/__local/flashcard?collectionId=$_selectedCollectionId',
        );
      },
      onQuiz: () {
        _stopAudioOnNavigation();
        context.push(
          _selectedCollectionId == null
              ? '/__local/quiz'
              : '/__local/quiz?collectionId=$_selectedCollectionId',
        );
      },
      onHome: () {
        _stopAudioOnNavigation();
        context.go('/__local/home');
      },
      onCommunity: () => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).localHomeFeaturePending),
        ),
      ),
      onCamera: () {
        _stopAudioOnNavigation();
        context.go('/__local/camera');
      },
      onLanguageSelect: (_) {
        _stopAudioOnNavigation();
        context.go('/__local/switch-language');
      },
      onProfile: () => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).localHomeFeaturePending),
        ),
      ),
      onNotifications: () => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).localHomeFeaturePending),
        ),
      ),
    );
  }
}
