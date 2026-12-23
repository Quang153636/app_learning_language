import 'package:app_learning_language/features/auth/domain/auth_repository.dart';
import 'package:app_learning_language/features/auth/domain/session_store.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/features/learning_environment/domain/learning_repository.dart';
import 'package:app_learning_language/features/learning_environment/presentation/learning_scope_controller.dart';
import 'package:app_learning_language/features/vocabulary/domain/library_repository.dart';
import 'package:app_learning_language/features/vocabulary/presentation/library_providers.dart';
import 'package:app_learning_language/features/vocabulary/presentation/pages/local_library_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class _Store implements SessionStore {
  String? token = 'a' * 64;
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> writeToken(String value) async => token = value;
  @override
  Future<void> clearToken() async => token = null;
}

class _AuthRepository implements AuthRepository {
  @override
  Future<SessionContext> currentSession() async => SessionContext(
    accountId: 'account-a',
    sessionId: 'session-a',
    absoluteExpiresAt: DateTime.utc(2027, 1),
    idleExpiresAt: DateTime.utc(2027, 1),
    activeEnvironmentId: 'environment-a',
    contextVersion: '1',
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LearningRepository implements LearningRepository {
  static const progress = LearningProgress(
    environmentId: 'environment-a',
    distinctItemsToday: 0,
    xpToday: 0,
    goalTarget: 10,
    pendingGoal: null,
    streakDays: 0,
    dueCount: 0,
    vocabularyTotal: 0,
  );

  @override
  Future<List<LearningEnvironment>> listEnvironments() async => const [
    LearningEnvironment(
      id: 'environment-a',
      language: 'EN',
      active: true,
      currentGoal: 10,
      pendingGoal: null,
      goalEtag: '"goal-1"',
      progress: progress,
    ),
  ];

  @override
  Future<LearningProgress> overview(
    String environmentId,
    String contextVersion,
  ) async => progress;

  @override
  Future<LearningStatistics> statistics(
    String environmentId,
    String contextVersion, {
    String range = 'overall',
  }) async => const LearningStatistics(
    environmentId: 'environment-a',
    savedItems: 0,
    distinctPracticedItems: 0,
    xpEarned: 0,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('local Library profile tab opens the guarded Profile route', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(
      initialLocation: '/__local/library',
      routes: [
        GoRoute(
          path: '/__local/library',
          builder: (_, _) => const LocalLibraryPage(),
        ),
        GoRoute(
          path: '/__local/profile',
          builder: (_, _) => const Scaffold(body: Text('PROFILE_RUNTIME')),
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(
      overrides: [
        authClockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 23)),
        sessionStoreProvider.overrideWithValue(_Store()),
        authRepositoryProvider.overrideWithValue(_AuthRepository()),
        learningRepositoryProvider.overrideWithValue(_LearningRepository()),
        libraryPageProvider.overrideWith(
          (_, _) async => const LibraryPage<LibraryItem>(
            items: [],
            nextCursor: null,
            hasMore: false,
          ),
        ),
        libraryCollectionsProvider.overrideWith((_, _) async => const []),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authSessionControllerProvider.notifier).restore();
    await container.read(learningScopeControllerProvider.notifier).load();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          locale: const Locale('vi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cộng đồng'));
    await tester.pump();
    expect(router.routeInformationProvider.value.uri.path, '/__local/library');
    expect(find.textContaining('chưa được kết nối'), findsOneWidget);
    await tester.tap(find.text('Cá nhân'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/__local/profile');
    expect(find.text('PROFILE_RUNTIME'), findsOneWidget);
  });
}
