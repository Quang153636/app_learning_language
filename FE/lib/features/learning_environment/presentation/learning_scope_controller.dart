import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/backend_api_client.dart';
import '../../../core/networking/backend_api_provider.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_session_controller.dart';
import '../data/learning_remote_repository.dart';
import '../domain/learning_repository.dart';

enum LearningPhase {
  idle,
  loading,
  empty,
  needsSelection,
  ready,
  error,
  outcomeUnknown,
}

final class LearningScopeState {
  const LearningScopeState(
    this.phase, {
    this.accountId,
    this.sessionId,
    this.contextVersion,
    this.active,
    this.environments = const [],
    this.progress,
    this.statistics,
    this.failure,
  });
  final LearningPhase phase;
  final String? accountId;
  final String? sessionId;
  final String? contextVersion;
  final LearningEnvironment? active;
  final List<LearningEnvironment> environments;
  final LearningProgress? progress;
  final LearningStatistics? statistics;
  final BackendFailureKind? failure;
}

final learningRepositoryProvider = Provider<LearningRepository>((ref) {
  final store = ref.watch(sessionStoreProvider);
  return LearningRemoteRepository(
    BackendApiClient(
      config: ref.watch(backendTransportConfigProvider),
      httpClient: ref.watch(backendHttpClientProvider),
      readSessionToken: store.readToken,
    ),
  );
});

final learningIntentKeyProvider = Provider<String Function()>(
  (ref) => () {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
  },
);

final learningScopeControllerProvider =
    NotifierProvider<LearningScopeController, LearningScopeState>(
      LearningScopeController.new,
    );

/// Keeps one authorized Account/Environment projection, never a preview fixture.
final class LearningScopeController extends Notifier<LearningScopeState> {
  int _generation = 0;
  String? _createIntentKey;
  String? _createIntentFingerprint;

  @override
  LearningScopeState build() {
    ref.listen(authSessionControllerProvider, (previous, next) {
      final before = previous?.session;
      final after = next.session;
      if (next.phase != AuthPhase.authenticated ||
          before?.accountId != after?.accountId ||
          before?.sessionId != after?.sessionId) {
        _reset();
      }
    });
    return const LearningScopeState(LearningPhase.idle);
  }

  Future<void> load() async {
    final auth = ref.read(authSessionControllerProvider);
    final session = auth.session;
    if (session == null ||
        !auth.canAccessLearningAt(ref.read(authClockProvider)())) {
      _reset();
      return;
    }
    final generation = ++_generation;
    await _load(
      session,
      session.activeEnvironmentId,
      session.contextVersion,
      generation,
    );
  }

  Future<void> reconcile() async {
    final auth = ref.read(authSessionControllerProvider);
    final origin = auth.session;
    if (origin == null ||
        !auth.canAccessLearningAt(ref.read(authClockProvider)())) {
      _reset();
      return;
    }
    final generation = ++_generation;
    state = LearningScopeState(
      LearningPhase.loading,
      accountId: origin.accountId,
      sessionId: origin.sessionId,
    );
    try {
      final current = await ref.read(authRepositoryProvider).currentSession();
      if (!_current(generation, origin)) return;
      if (current.accountId != origin.accountId ||
          current.sessionId != origin.sessionId ||
          !current.absoluteExpiresAt.isAfter(ref.read(authClockProvider)()) ||
          !current.idleExpiresAt.isAfter(ref.read(authClockProvider)())) {
        throw const LearningContractException();
      }
      await _load(
        origin,
        current.activeEnvironmentId,
        current.contextVersion,
        generation,
      );
    } catch (error) {
      await _fail(error, origin, generation);
    }
  }

  /// Re-read Backend credit after an accepted Study assessment in this context.
  Future<void> refreshProgress() async {
    final snapshot = state;
    final origin = ref.read(authSessionControllerProvider).session;
    if (snapshot.phase != LearningPhase.ready ||
        origin == null ||
        snapshot.accountId != origin.accountId ||
        snapshot.sessionId != origin.sessionId ||
        snapshot.active == null ||
        snapshot.contextVersion == null ||
        !ref
            .read(authSessionControllerProvider)
            .canAccessLearningAt(ref.read(authClockProvider)())) {
      return;
    }
    final generation = ++_generation;
    final environmentId = snapshot.active!.id;
    final contextVersion = snapshot.contextVersion!;
    try {
      final repo = ref.read(learningRepositoryProvider);
      final progress = await repo.overview(environmentId, contextVersion);
      if (!_current(generation, origin) ||
          state.active?.id != environmentId ||
          state.contextVersion != contextVersion) {
        return;
      }
      final statistics = await repo.statistics(environmentId, contextVersion);
      if (!_current(generation, origin) ||
          state.active?.id != environmentId ||
          state.contextVersion != contextVersion) {
        return;
      }
      state = LearningScopeState(
        LearningPhase.ready,
        accountId: snapshot.accountId,
        sessionId: snapshot.sessionId,
        contextVersion: contextVersion,
        active: snapshot.active,
        environments: snapshot.environments,
        progress: progress,
        statistics: statistics,
      );
    } catch (error) {
      await _fail(error, origin, generation);
    }
  }

  Future<void> switchTo(String environmentId) async {
    final snapshot = state;
    final origin = ref.read(authSessionControllerProvider).session;
    if (!const {
          LearningPhase.ready,
          LearningPhase.needsSelection,
        }.contains(snapshot.phase) ||
        origin == null ||
        snapshot.accountId != origin.accountId ||
        snapshot.sessionId != origin.sessionId ||
        !snapshot.environments.any((item) => item.id == environmentId) ||
        snapshot.contextVersion == null) {
      return;
    }
    if (snapshot.active?.id == environmentId) return;
    final generation = ++_generation;
    state = LearningScopeState(
      LearningPhase.loading,
      accountId: origin.accountId,
      sessionId: origin.sessionId,
    );
    try {
      final selected = await ref
          .read(learningRepositoryProvider)
          .switchEnvironment(environmentId, snapshot.contextVersion!);
      if (!_current(generation, origin)) return;
      state = LearningScopeState(
        LearningPhase.loading,
        accountId: origin.accountId,
        sessionId: origin.sessionId,
        contextVersion: selected.contextVersion,
      );
      await _load(origin, environmentId, selected.contextVersion, generation);
    } catch (error) {
      await _fail(error, origin, generation);
    }
  }

  Future<void> create({
    required String language,
    required int goal,
    String? confirmedLearningZone,
  }) async {
    final snapshot = state;
    final origin = ref.read(authSessionControllerProvider).session;
    if (origin == null ||
        !const {
          LearningPhase.empty,
          LearningPhase.ready,
        }.contains(snapshot.phase) ||
        snapshot.accountId != origin.accountId ||
        snapshot.sessionId != origin.sessionId ||
        snapshot.environments.any((item) => item.language == language) ||
        (snapshot.phase == LearningPhase.empty &&
            confirmedLearningZone == null)) {
      return;
    }
    final generation = ++_generation;
    final intentFingerprint = '$language|$goal|${confirmedLearningZone ?? ''}';
    if (_createIntentFingerprint != intentFingerprint) {
      _createIntentKey = null;
      _createIntentFingerprint = intentFingerprint;
    }
    _createIntentKey ??= ref.read(learningIntentKeyProvider)();
    state = LearningScopeState(
      LearningPhase.loading,
      accountId: origin.accountId,
      sessionId: origin.sessionId,
    );
    try {
      final created = await ref
          .read(learningRepositoryProvider)
          .createEnvironment(
            language: language,
            goal: goal,
            confirmedLearningZone: snapshot.phase == LearningPhase.empty
                ? confirmedLearningZone
                : null,
            idempotencyKey: _createIntentKey!,
          );
      if (!_current(generation, origin)) return;
      _createIntentKey = null;
      _createIntentFingerprint = null;
      if (snapshot.phase == LearningPhase.empty) {
        final current = await ref.read(authRepositoryProvider).currentSession();
        if (!_current(generation, origin)) return;
        if (!created.active ||
            current.accountId != origin.accountId ||
            current.sessionId != origin.sessionId ||
            current.activeEnvironmentId != created.id) {
          throw const LearningContractException();
        }
        await _load(origin, created.id, current.contextVersion, generation);
      } else {
        final selected = await ref
            .read(learningRepositoryProvider)
            .switchEnvironment(created.id, snapshot.contextVersion!);
        if (!_current(generation, origin)) return;
        await _load(origin, created.id, selected.contextVersion, generation);
      }
    } catch (error) {
      if (error is BackendApiException && !error.outcomeUnknown) {
        _createIntentKey = null;
        _createIntentFingerprint = null;
      }
      await _fail(error, origin, generation, mutation: true);
    }
  }

  Future<void> changeGoal(int goal) async {
    final snapshot = state;
    final origin = ref.read(authSessionControllerProvider).session;
    if (snapshot.phase != LearningPhase.ready ||
        origin == null ||
        snapshot.accountId != origin.accountId ||
        snapshot.sessionId != origin.sessionId ||
        snapshot.active == null ||
        snapshot.contextVersion == null) {
      return;
    }
    final generation = ++_generation;
    state = LearningScopeState(
      LearningPhase.loading,
      accountId: origin.accountId,
      sessionId: origin.sessionId,
    );
    try {
      await ref
          .read(learningRepositoryProvider)
          .changeGoal(snapshot.active!.id, goal, snapshot.active!.goalEtag);
      if (!_current(generation, origin)) return;
      await _load(
        origin,
        snapshot.active!.id,
        snapshot.contextVersion!,
        generation,
      );
    } catch (error) {
      await _fail(error, origin, generation, mutation: true);
    }
  }

  Future<void> _load(
    SessionContext origin,
    String? activeId,
    String contextVersion,
    int generation,
  ) async {
    state = LearningScopeState(
      LearningPhase.loading,
      accountId: origin.accountId,
      sessionId: origin.sessionId,
      contextVersion: contextVersion,
    );
    try {
      final items = await ref
          .read(learningRepositoryProvider)
          .listEnvironments();
      if (!_current(generation, origin)) return;
      if (items.isEmpty && activeId == null) {
        state = LearningScopeState(
          LearningPhase.empty,
          accountId: origin.accountId,
          sessionId: origin.sessionId,
          contextVersion: contextVersion,
        );
        return;
      }
      if (items.isNotEmpty &&
          activeId == null &&
          items.every((item) => !item.active)) {
        state = LearningScopeState(
          LearningPhase.needsSelection,
          accountId: origin.accountId,
          sessionId: origin.sessionId,
          contextVersion: contextVersion,
          environments: items,
        );
        return;
      }
      final active = items
          .where((item) => item.id == activeId && item.active)
          .toList();
      if (active.length != 1) throw const LearningContractException();
      final repo = ref.read(learningRepositoryProvider);
      final progress = await repo.overview(activeId!, contextVersion);
      if (!_current(generation, origin)) return;
      final statistics = await repo.statistics(activeId, contextVersion);
      if (!_current(generation, origin)) return;
      state = LearningScopeState(
        LearningPhase.ready,
        accountId: origin.accountId,
        sessionId: origin.sessionId,
        contextVersion: contextVersion,
        active: active.single,
        environments: items,
        progress: progress,
        statistics: statistics,
      );
    } catch (error) {
      await _fail(error, origin, generation);
    }
  }

  Future<void> _fail(
    Object error,
    SessionContext origin,
    int generation, {
    bool mutation = false,
  }) async {
    if (!_current(generation, origin)) return;
    if (error is BackendApiException &&
        error.kind == BackendFailureKind.unauthenticated) {
      await ref
          .read(authSessionControllerProvider.notifier)
          .invalidateProtectedSession(
            accountId: origin.accountId,
            sessionId: origin.sessionId,
          );
      return;
    }
    state = LearningScopeState(
      mutation && error is BackendApiException && error.outcomeUnknown
          ? LearningPhase.outcomeUnknown
          : LearningPhase.error,
      accountId: origin.accountId,
      sessionId: origin.sessionId,
      failure: error is BackendApiException
          ? error.kind
          : BackendFailureKind.invalidResponse,
    );
  }

  bool _current(int generation, SessionContext origin) {
    final auth = ref.read(authSessionControllerProvider);
    return generation == _generation &&
        auth.phase == AuthPhase.authenticated &&
        auth.session?.accountId == origin.accountId &&
        auth.session?.sessionId == origin.sessionId &&
        auth.canAccessLearningAt(ref.read(authClockProvider)());
  }

  void _reset() {
    _generation++;
    _createIntentKey = null;
    _createIntentFingerprint = null;
    state = const LearningScopeState(LearningPhase.idle);
  }
}
