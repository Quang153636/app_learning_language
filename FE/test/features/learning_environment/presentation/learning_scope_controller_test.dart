import 'dart:async';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/features/auth/domain/auth_repository.dart';
import 'package:app_learning_language/features/auth/domain/session_store.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/features/learning_environment/domain/learning_repository.dart';
import 'package:app_learning_language/features/learning_environment/presentation/learning_scope_controller.dart';
import 'package:app_learning_language/features/learning_environment/presentation/pages/local_learning_pages.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const account = '11111111-1111-4111-8111-111111111111';
  const session = '22222222-2222-4222-8222-222222222222';
  const en = '33333333-3333-4333-8333-333333333333';
  const zh = '44444444-4444-4444-8444-444444444444';
  final now = DateTime.utc(2026, 12, 20);
  SessionContext context(String? id, String version) => SessionContext(
    accountId: account,
    sessionId: session,
    absoluteExpiresAt: now.add(const Duration(days: 1)),
    idleExpiresAt: now.add(const Duration(hours: 1)),
    activeEnvironmentId: id,
    contextVersion: version,
  );
  LearningProgress progress(String id) => LearningProgress(
    environmentId: id,
    distinctItemsToday: 2,
    xpToday: 20,
    goalTarget: 10,
    pendingGoal: null,
    streakDays: 3,
    dueCount: 1,
    vocabularyTotal: 5,
  );
  LearningEnvironment environment(String id, String language, bool active) =>
      LearningEnvironment(
        id: id,
        language: language,
        active: active,
        currentGoal: 10,
        pendingGoal: null,
        goalEtag: '"goal-1"',
        progress: progress(id),
      );

  late _Store store;
  late _AuthRepo authRepo;
  late _LearningRepo learningRepo;
  late ProviderContainer container;
  late int intentCounter;
  setUp(() {
    store = _Store('a' * 64);
    authRepo = _AuthRepo(context(null, '0'));
    learningRepo = _LearningRepo();
    intentCounter = 0;
    container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(authRepo),
        authClockProvider.overrideWithValue(() => now),
        learningRepositoryProvider.overrideWithValue(learningRepo),
        learningIntentKeyProvider.overrideWithValue(
          () => 'intent-${++intentCounter}',
        ),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<void> showLocalHome(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('vi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const LocalHomePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final (language, id, label) in [
    ('EN', en, 'Tiếng Anh'),
    ('ZH', zh, 'Tiếng Trung'),
    ('JA', '55555555-5555-4555-8555-555555555555', 'Tiếng Nhật'),
    ('KO', '66666666-6666-4666-8666-666666666666', 'Tiếng Hàn'),
  ]) {
    testWidgets('local Home review label follows $language Environment', (
      tester,
    ) async {
      authRepo.value = context(id, '7');
      learningRepo.items = [environment(id, language, true)];
      learningRepo.progress = progress(id);
      learningRepo.stats = LearningStatistics(
        environmentId: id,
        savedItems: 0,
        distinctPracticedItems: 0,
        xpEarned: 0,
      );
      await container.read(authSessionControllerProvider.notifier).restore();
      await container.read(learningScopeControllerProvider.notifier).load();
      await showLocalHome(tester);
      expect(find.byTooltip('Lịch sử học tập'), findsOneWidget);
      expect(find.text('1 từ $label đến hạn hôm nay'), findsOneWidget);
      if (language != 'EN') {
        expect(find.text('1 từ Tiếng Anh đến hạn hôm nay'), findsNothing);
      }
    });
  }

  testWidgets('local Home review label changes after Environment switch', (
    tester,
  ) async {
    authRepo.value = context(en, '7');
    learningRepo.items = [
      environment(en, 'EN', true),
      environment(zh, 'ZH', false),
    ];
    learningRepo.progress = progress(en);
    learningRepo.stats = LearningStatistics(
      environmentId: en,
      savedItems: 0,
      distinctPracticedItems: 0,
      xpEarned: 0,
    );
    await container.read(authSessionControllerProvider.notifier).restore();
    final scope = container.read(learningScopeControllerProvider.notifier);
    await scope.load();
    await showLocalHome(tester);
    expect(find.text('1 từ Tiếng Anh đến hạn hôm nay'), findsOneWidget);

    learningRepo.switchResult = const ActiveSelection(zh, '8');
    learningRepo.items = [
      environment(en, 'EN', false),
      environment(zh, 'ZH', true),
    ];
    learningRepo.progress = progress(zh);
    learningRepo.stats = LearningStatistics(
      environmentId: zh,
      savedItems: 0,
      distinctPracticedItems: 0,
      xpEarned: 0,
    );
    await scope.switchTo(zh);
    await tester.pumpAndSettle();
    expect(find.text('1 từ Tiếng Trung đến hạn hôm nay'), findsOneWidget);
    expect(find.text('1 từ Tiếng Anh đến hạn hôm nay'), findsNothing);
  });

  test('I11 with no Environment enters real empty Choose state', () async {
    await container.read(authSessionControllerProvider.notifier).restore();
    learningRepo.items = [];
    await container.read(learningScopeControllerProvider.notifier).load();
    expect(
      container.read(learningScopeControllerProvider).phase,
      LearningPhase.empty,
    );
  });

  test(
    'owned Environments with no active selection require E03 selection',
    () async {
      learningRepo.items = [environment(en, 'EN', false)];
      learningRepo.switchResult = const ActiveSelection(en, '1');
      await container.read(authSessionControllerProvider.notifier).restore();
      final scope = container.read(learningScopeControllerProvider.notifier);
      await scope.load();
      expect(
        container.read(learningScopeControllerProvider).phase,
        LearningPhase.needsSelection,
      );
      learningRepo.items = [environment(en, 'EN', true)];
      learningRepo.progress = progress(en);
      learningRepo.stats = LearningStatistics(
        environmentId: en,
        savedItems: 0,
        distinctPracticedItems: 0,
        xpEarned: 0,
      );
      await scope.switchTo(en);
      expect(
        container.read(learningScopeControllerProvider).phase,
        LearningPhase.ready,
      );
    },
  );

  test('active I11 Environment loads P01/P02 and never uses preview', () async {
    authRepo.value = context(en, '7');
    learningRepo.items = [environment(en, 'EN', true)];
    learningRepo.progress = progress(en);
    learningRepo.stats = LearningStatistics(
      environmentId: en,
      savedItems: 5,
      distinctPracticedItems: 4,
      xpEarned: 100,
    );
    await container.read(authSessionControllerProvider.notifier).restore();
    await container.read(learningScopeControllerProvider.notifier).load();
    final state = container.read(learningScopeControllerProvider);
    expect(state.phase, LearningPhase.ready);
    expect(state.active?.id, en);
    expect(state.progress?.xpToday, 20);
    expect(state.statistics?.xpEarned, 100);
    expect(learningRepo.lastContext, '7');
  });

  test(
    'accepted Study refreshes P01/P02 without dropping active context',
    () async {
      authRepo.value = context(en, '7');
      learningRepo.items = [environment(en, 'EN', true)];
      learningRepo.progress = progress(en);
      learningRepo.stats = const LearningStatistics(
        environmentId: en,
        savedItems: 5,
        distinctPracticedItems: 1,
        xpEarned: 10,
      );
      await container.read(authSessionControllerProvider.notifier).restore();
      final scope = container.read(learningScopeControllerProvider.notifier);
      await scope.load();
      learningRepo.progress = LearningProgress(
        environmentId: en,
        distinctItemsToday: 3,
        xpToday: 30,
        goalTarget: 10,
        pendingGoal: null,
        streakDays: 3,
        dueCount: 0,
        vocabularyTotal: 5,
      );
      learningRepo.stats = const LearningStatistics(
        environmentId: en,
        savedItems: 5,
        distinctPracticedItems: 3,
        xpEarned: 30,
      );
      await scope.refreshProgress();
      final state = container.read(learningScopeControllerProvider);
      expect(state.phase, LearningPhase.ready);
      expect(state.contextVersion, '7');
      expect(state.progress?.xpToday, 30);
      expect(state.statistics?.xpEarned, 30);
    },
  );

  test(
    'E03 clears prior Home before new P01 finishes and ignores late result',
    () async {
      authRepo.value = context(en, '7');
      learningRepo.items = [
        environment(en, 'EN', true),
        environment(zh, 'ZH', false),
      ];
      learningRepo.progress = progress(en);
      learningRepo.stats = LearningStatistics(
        environmentId: en,
        savedItems: 5,
        distinctPracticedItems: 4,
        xpEarned: 100,
      );
      await container.read(authSessionControllerProvider.notifier).restore();
      final scope = container.read(learningScopeControllerProvider.notifier);
      await scope.load();
      final pending = Completer<LearningProgress>();
      learningRepo.switchResult = const ActiveSelection(zh, '8');
      learningRepo.items = [
        environment(en, 'EN', false),
        environment(zh, 'ZH', true),
      ];
      learningRepo.overviewAction = () => pending.future;
      final switching = scope.switchTo(zh);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(learningScopeControllerProvider).progress, isNull);
      expect(
        container.read(learningScopeControllerProvider).contextVersion,
        '8',
      );
      await container
          .read(authSessionControllerProvider.notifier)
          .logout(allDevices: false);
      pending.complete(progress(zh));
      await switching;
      expect(
        container.read(learningScopeControllerProvider).phase,
        LearningPhase.idle,
      );
    },
  );

  test(
    'protected 401 revokes local access and clears private projection',
    () async {
      authRepo.value = context(en, '7');
      learningRepo.listError = const BackendApiException(
        kind: BackendFailureKind.unauthenticated,
        status: 401,
      );
      await container.read(authSessionControllerProvider.notifier).restore();
      await container.read(learningScopeControllerProvider.notifier).load();
      expect(store.token, isNull);
      expect(
        container.read(learningScopeControllerProvider).phase,
        LearningPhase.idle,
      );
    },
  );

  test(
    'first E02 requires confirmed zone and follows I11 before Home',
    () async {
      learningRepo.items = [];
      learningRepo.created = const CreatedEnvironment(en, 'EN', true);
      learningRepo.afterCreate = () => authRepo.value = context(en, '1');
      await container.read(authSessionControllerProvider.notifier).restore();
      final scope = container.read(learningScopeControllerProvider.notifier);
      await scope.load();
      await scope.create(language: 'EN', goal: 10);
      expect(learningRepo.createCalls, 0);
      learningRepo.items = [environment(en, 'EN', true)];
      learningRepo.progress = progress(en);
      learningRepo.stats = const LearningStatistics(
        environmentId: en,
        savedItems: 0,
        distinctPracticedItems: 0,
        xpEarned: 0,
      );
      await scope.create(
        language: 'EN',
        goal: 10,
        confirmedLearningZone: 'Asia/Ho_Chi_Minh',
      );
      expect(learningRepo.createCalls, 1);
      expect(learningRepo.lastZone, 'Asia/Ho_Chi_Minh');
      expect(
        container.read(learningScopeControllerProvider).phase,
        LearningPhase.ready,
      );
    },
  );

  test(
    'unknown E02 outcome stops mutation and requires reconciliation',
    () async {
      await container.read(authSessionControllerProvider.notifier).restore();
      final scope = container.read(learningScopeControllerProvider.notifier);
      await scope.load();
      learningRepo.createError = const BackendApiException(
        kind: BackendFailureKind.timeout,
        outcomeUnknown: true,
      );
      await scope.create(
        language: 'EN',
        goal: 10,
        confirmedLearningZone: 'Asia/Ho_Chi_Minh',
      );
      expect(
        container.read(learningScopeControllerProvider).phase,
        LearningPhase.outcomeUnknown,
      );
      expect(learningRepo.createCalls, 1);
      expect(learningRepo.lastKey, 'intent-1');
      await scope.reconcile();
      await scope.create(
        language: 'ZH',
        goal: 20,
        confirmedLearningZone: 'Asia/Ho_Chi_Minh',
      );
      expect(learningRepo.lastKey, 'intent-2');
    },
  );

  test('definitive E02 rejection permits a corrected fresh intent', () async {
    await container.read(authSessionControllerProvider.notifier).restore();
    final scope = container.read(learningScopeControllerProvider.notifier);
    await scope.load();
    learningRepo.createError = const BackendApiException(
      kind: BackendFailureKind.invalidRequest,
      status: 400,
    );
    await scope.create(
      language: 'EN',
      goal: 10,
      confirmedLearningZone: 'Invalid/Zone',
    );
    expect(learningRepo.lastKey, 'intent-1');
    learningRepo.createError = null;
    learningRepo.created = const CreatedEnvironment(en, 'EN', true);
    learningRepo.afterCreate = () => authRepo.value = context(en, '1');
    learningRepo.items = [];
    learningRepo.progress = progress(en);
    learningRepo.stats = const LearningStatistics(
      environmentId: en,
      savedItems: 0,
      distinctPracticedItems: 0,
      xpEarned: 0,
    );
    await scope.reconcile();
    learningRepo.items = [environment(en, 'EN', true)];
    await scope.create(
      language: 'EN',
      goal: 10,
      confirmedLearningZone: 'Asia/Ho_Chi_Minh',
    );
    expect(learningRepo.lastKey, 'intent-2');
    expect(
      container.read(learningScopeControllerProvider).phase,
      LearningPhase.ready,
    );
  });

  test(
    'E04 retains today Goal and shows Backend pending next-day Goal',
    () async {
      authRepo.value = context(en, '7');
      learningRepo.items = [environment(en, 'EN', true)];
      learningRepo.progress = progress(en);
      learningRepo.stats = const LearningStatistics(
        environmentId: en,
        savedItems: 5,
        distinctPracticedItems: 4,
        xpEarned: 100,
      );
      learningRepo.goalResult = const GoalChange(
        currentGoal: 10,
        pendingGoal: 20,
        etag: '"goal-2"',
      );
      learningRepo.afterGoal = () => learningRepo.items = [
        LearningEnvironment(
          id: en,
          language: 'EN',
          active: true,
          currentGoal: 10,
          pendingGoal: 20,
          goalEtag: '"goal-2"',
          progress: progress(en),
        ),
      ];
      await container.read(authSessionControllerProvider.notifier).restore();
      final scope = container.read(learningScopeControllerProvider.notifier);
      await scope.load();
      await scope.changeGoal(20);
      final state = container.read(learningScopeControllerProvider);
      expect(learningRepo.lastGoalEtag, '"goal-1"');
      expect(state.phase, LearningPhase.ready);
      expect(state.progress!.goalTarget, 10);
      expect(state.active!.pendingGoal, 20);
    },
  );
}

final class _Store implements SessionStore {
  _Store(this.token);
  String? token;
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> writeToken(String value) async => token = value;
  @override
  Future<void> clearToken() async => token = null;
}

final class _AuthRepo implements AuthRepository {
  _AuthRepo(this.value);
  SessionContext value;
  @override
  Future<SessionContext> currentSession() async => value;
  @override
  Future<IssuedSession> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) => throw UnimplementedError();
  @override
  Future<void> logout({
    required bool allDevices,
    required String token,
  }) async {}
}

final class _LearningRepo implements LearningRepository {
  List<LearningEnvironment> items = [];
  LearningProgress? progress;
  LearningStatistics? stats;
  ActiveSelection? switchResult;
  Object? listError;
  Object? createError;
  CreatedEnvironment? created;
  void Function()? afterCreate;
  int createCalls = 0;
  String? lastZone;
  String? lastKey;
  String? lastContext;
  GoalChange? goalResult;
  void Function()? afterGoal;
  String? lastGoalEtag;
  Future<LearningProgress> Function()? overviewAction;
  @override
  Future<List<LearningEnvironment>> listEnvironments() async {
    if (listError != null) throw listError!;
    return items;
  }

  @override
  Future<CreatedEnvironment> createEnvironment({
    required String language,
    required int goal,
    String? confirmedLearningZone,
    required String idempotencyKey,
  }) async {
    createCalls++;
    lastZone = confirmedLearningZone;
    lastKey = idempotencyKey;
    if (createError != null) throw createError!;
    afterCreate?.call();
    return created!;
  }

  @override
  Future<ActiveSelection> switchEnvironment(
    String environmentId,
    String expectedContextVersion,
  ) async => switchResult!;
  @override
  Future<GoalChange> changeGoal(
    String environmentId,
    int goal,
    String goalEtag,
  ) async {
    lastGoalEtag = goalEtag;
    afterGoal?.call();
    return goalResult!;
  }

  @override
  Future<LearningProgress> overview(
    String environmentId,
    String contextVersion,
  ) async {
    lastContext = contextVersion;
    return overviewAction != null ? overviewAction!() : progress!;
  }

  @override
  Future<LearningStatistics> statistics(
    String environmentId,
    String contextVersion, {
    String range = 'overall',
  }) async => stats!;
}
