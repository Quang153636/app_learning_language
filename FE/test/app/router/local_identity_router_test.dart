import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/core/design_system/components/app_environment_switch_chip.dart';
import 'package:app_learning_language/app/router/app_router.dart';
import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_api_provider.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/auth/domain/auth_repository.dart';
import 'package:app_learning_language/features/auth/domain/session_store.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/features/auth/presentation/pages/local_session_page.dart';
import 'package:app_learning_language/features/auth/presentation/pages/login_page.dart';
import 'package:app_learning_language/features/learning_environment/domain/learning_repository.dart';
import 'package:app_learning_language/features/learning_environment/presentation/learning_scope_controller.dart';
import 'package:app_learning_language/features/learning_environment/presentation/pages/local_learning_pages.dart';
import 'package:app_learning_language/features/home/presentation/widgets/home_widgets.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // The Preview build intentionally removes every /__local route. Exercise
  // local guard behavior in the runtime build, and the Preview boundary here.
  const previewMode = bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW');
  if (previewMode) {
    testWidgets('Preview router excludes local session routes', (tester) async {
      final container = ProviderContainer(
        overrides: [localIdentityRuntimeProvider.overrideWithValue(true)],
      );
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      expect(
        router.routeInformationProvider.value.uri.path,
        '/__preview/choose-language',
      );
      expect(
        router.configuration.routes.whereType<GoRoute>().any(
          (route) => route.path.startsWith('/__local/'),
        ),
        isFalse,
      );
    });
  } else {
    testWidgets(
      'fresh verified login with no Environment opens Choose Language',
      (tester) async {
        final store = _Store();
        final repo = _Repository();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localIdentityRuntimeProvider.overrideWithValue(true),
              backendTransportConfigProvider.overrideWithValue(
                BackendTransportConfig.fromValues(
                  enabled: true,
                  debugMode: true,
                  baseUrl: 'http://127.0.0.1:3000/api/v1',
                ),
              ),
              sessionStoreProvider.overrideWithValue(store),
              authRepositoryProvider.overrideWithValue(repo),
              learningRepositoryProvider.overrideWithValue(
                _EmptyLearningRepository(),
              ),
            ],
            child: const LingoLensApp(),
          ),
        );
        await tester.pumpAndSettle();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(LingoLensApp)),
        );
        container.read(appRouterProvider).go('/register');
        await tester.pumpAndSettle();
        container.read(appRouterProvider).push('/login');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('login-email')),
          'new@example.test',
        );
        await tester.enterText(
          find.byKey(const ValueKey('login-password')),
          'synthetic-password',
        );
        await tester.ensureVisible(find.text('Đăng nhập').last);
        await tester.tap(find.text('Đăng nhập').last);
        await tester.pumpAndSettle();
        expect(
          container.read(authSessionControllerProvider).phase,
          AuthPhase.authenticated,
        );
        expect(repo.lastRememberMe, isTrue);
        expect(store.token, 'a' * 64);
        expect(
          container
              .read(appRouterProvider)
              .routeInformationProvider
              .value
              .uri
              .path,
          '/__local/choose-language',
        );
        expect(find.byType(LocalChooseLanguagePage), findsOneWidget);
        expect(find.byType(LoginPage), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localIdentityRuntimeProvider.overrideWithValue(true),
              sessionStoreProvider.overrideWithValue(store),
              authRepositoryProvider.overrideWithValue(repo),
              learningRepositoryProvider.overrideWithValue(
                _EmptyLearningRepository(),
              ),
            ],
            child: const LingoLensApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(repo.currentSessionCalls, greaterThanOrEqualTo(2));
        expect(find.byType(LocalChooseLanguagePage), findsOneWidget);
      },
    );

    testWidgets(
      'fresh verified login with active Environment opens owned Home',
      (tester) async {
        const environmentId = '33333333-3333-4333-8333-333333333333';
        final store = _Store();
        final repo = _Repository()..activeEnvironmentId = environmentId;
        final progress = LearningProgress(
          environmentId: environmentId,
          distinctItemsToday: 1,
          xpToday: 10,
          goalTarget: 10,
          pendingGoal: null,
          streakDays: 1,
          dueCount: 0,
          vocabularyTotal: 1,
        );
        final learning = _EmptyLearningRepository()
          ..items = [
            LearningEnvironment(
              id: environmentId,
              language: 'EN',
              active: true,
              currentGoal: 10,
              pendingGoal: null,
              goalEtag: '"goal-1"',
              progress: progress,
            ),
          ]
          ..progress = progress
          ..statisticsValue = const LearningStatistics(
            environmentId: environmentId,
            savedItems: 1,
            distinctPracticedItems: 1,
            xpEarned: 10,
          );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localIdentityRuntimeProvider.overrideWithValue(true),
              backendTransportConfigProvider.overrideWithValue(
                BackendTransportConfig.fromValues(
                  enabled: true,
                  debugMode: true,
                  baseUrl: 'http://127.0.0.1:3000/api/v1',
                ),
              ),
              sessionStoreProvider.overrideWithValue(store),
              authRepositoryProvider.overrideWithValue(repo),
              learningRepositoryProvider.overrideWithValue(learning),
            ],
            child: const LingoLensApp(),
          ),
        );
        await tester.pumpAndSettle();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(LingoLensApp)),
        );
        container.read(appRouterProvider).go('/register');
        await tester.pumpAndSettle();
        container.read(appRouterProvider).push('/login');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('login-email')),
          'existing@example.test',
        );
        await tester.enterText(
          find.byKey(const ValueKey('login-password')),
          'synthetic-password',
        );
        await tester.tap(find.byType(Checkbox));
        await tester.ensureVisible(find.text('Đăng nhập').last);
        await tester.tap(find.text('Đăng nhập').last);
        await tester.pumpAndSettle();
        expect(repo.lastRememberMe, isFalse);
        expect(store.token, 'a' * 64);
        expect(find.byType(LocalHomePage), findsOneWidget);
        expect(
          container.read(learningScopeControllerProvider).active?.id,
          environmentId,
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localIdentityRuntimeProvider.overrideWithValue(true),
              sessionStoreProvider.overrideWithValue(store),
              authRepositoryProvider.overrideWithValue(repo),
              learningRepositoryProvider.overrideWithValue(learning),
            ],
            child: const LingoLensApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(LocalHomePage), findsOneWidget);
        expect(repo.currentSessionCalls, greaterThanOrEqualTo(2));
      },
    );

    testWidgets(
      'local session route denies unverified access and revokes on logout',
      (tester) async {
        final store = _Store();
        final repo = _Repository();
        final container = ProviderContainer(
          overrides: [
            localIdentityRuntimeProvider.overrideWithValue(true),
            sessionStoreProvider.overrideWithValue(store),
            authRepositoryProvider.overrideWithValue(repo),
            learningRepositoryProvider.overrideWithValue(
              _EmptyLearningRepository(),
            ),
          ],
        );
        addTearDown(container.dispose);
        final router = container.read(appRouterProvider);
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

        router.go('/__local/session');
        await tester.pumpAndSettle();
        expect(find.byType(LoginPage), findsOneWidget);
        expect(find.byType(LocalSessionPage), findsNothing);

        store.token = 'a' * 64;
        await container.read(authSessionControllerProvider.notifier).restore();
        router.go('/__local/session');
        await tester.pumpAndSettle();
        expect(find.byType(LocalChooseLanguagePage), findsOneWidget);

        await tester.tap(find.byTooltip('Quay lại'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Đăng xuất').last);
        await tester.pumpAndSettle();
        expect(repo.logoutCalls, 1);
        expect(store.token, isNull);
        expect(find.byType(LocalSessionPage), findsNothing);
      },
    );

    testWidgets(
      'unknown remote logout is disclosed without restoring private UI',
      (tester) async {
        final store = _Store()..token = 'a' * 64;
        final repo = _Repository()
          ..logoutError = const BackendApiException(
            kind: BackendFailureKind.timeout,
            outcomeUnknown: true,
          );
        final container = ProviderContainer(
          overrides: [
            localIdentityRuntimeProvider.overrideWithValue(true),
            sessionStoreProvider.overrideWithValue(store),
            authRepositoryProvider.overrideWithValue(repo),
          ],
        );
        addTearDown(container.dispose);
        final controller = container.read(
          authSessionControllerProvider.notifier,
        );
        await controller.restore();
        await controller.logout(allDevices: false);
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
              home: LoginPage(onBack: () {}, onRegister: () {}),
            ),
          ),
        );

        expect(store.token, isNull);
        expect(
          find.text(
            'Đã xóa phiên trên thiết bị. Backend chưa xác nhận thu hồi phiên.',
          ),
          findsOneWidget,
        );
        expect(find.byType(LocalSessionPage), findsNothing);
      },
    );

    testWidgets('startup does not unlock learning on I11 network failure', (
      tester,
    ) async {
      final store = _Store()..token = 'a' * 64;
      final repo = _Repository()
        ..currentError = const BackendApiException(
          kind: BackendFailureKind.network,
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localIdentityRuntimeProvider.overrideWithValue(true),
            sessionStoreProvider.overrideWithValue(store),
            authRepositoryProvider.overrideWithValue(repo),
          ],
          child: const LingoLensApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LocalReconnectPage), findsOneWidget);
      expect(find.byType(LocalSessionPage), findsNothing);
      expect(store.token, 'a' * 64);
    });

    testWidgets('verified active Environment opens Home with Backend figures', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(393, 851));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const environmentId = '33333333-3333-4333-8333-333333333333';
      final store = _Store()..token = 'a' * 64;
      final auth = _Repository()..activeEnvironmentId = environmentId;
      final progress = LearningProgress(
        environmentId: environmentId,
        distinctItemsToday: 2,
        xpToday: 20,
        goalTarget: 10,
        pendingGoal: null,
        streakDays: 3,
        dueCount: 1,
        vocabularyTotal: 5,
      );
      final learning = _EmptyLearningRepository()
        ..items = [
          LearningEnvironment(
            id: environmentId,
            language: 'EN',
            active: true,
            currentGoal: 10,
            pendingGoal: null,
            goalEtag: '"goal-1"',
            progress: progress,
          ),
        ]
        ..progress = progress
        ..statisticsValue = const LearningStatistics(
          environmentId: environmentId,
          savedItems: 5,
          distinctPracticedItems: 4,
          xpEarned: 80,
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localIdentityRuntimeProvider.overrideWithValue(true),
            sessionStoreProvider.overrideWithValue(store),
            authRepositoryProvider.overrideWithValue(auth),
            learningRepositoryProvider.overrideWithValue(learning),
          ],
          child: const LingoLensApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LocalHomePage), findsOneWidget);
      expect(find.text('80'), findsOneWidget);
      expect(find.text('2 / 10 từ'), findsOneWidget);
      expect(find.text('EN Tiếng Anh'), findsOneWidget);
      expect(find.byType(CameraHero), findsOneWidget);
      expect(find.byType(CommunityCard), findsNWidgets(2));
      expect(
        find.text('AI Camera chưa khả dụng trong bản local này'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Chưa khả dụng'),
            )
            .onPressed,
        isNull,
      );
      expect(
        (tester.getTopLeft(find.byType(AppEnvironmentSwitchChip)).dy -
                tester.getTopLeft(find.text('Chào bạn!')).dy)
            .abs(),
        lessThan(30),
      );
      expect(find.text('Minh'), findsNothing);
      expect(find.text('IELTS Vocab Club'), findsNothing);
    });

    testWidgets('local Home stays usable at 320 width and 200 percent text', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const environmentId = '33333333-3333-4333-8333-333333333333';
      final progress = LearningProgress(
        environmentId: environmentId,
        distinctItemsToday: 2,
        xpToday: 20,
        goalTarget: 10,
        pendingGoal: null,
        streakDays: 3,
        dueCount: 1,
        vocabularyTotal: 5,
      );
      final learning = _EmptyLearningRepository()
        ..items = [
          LearningEnvironment(
            id: environmentId,
            language: 'EN',
            active: true,
            currentGoal: 10,
            pendingGoal: null,
            goalEtag: '"goal-1"',
            progress: progress,
          ),
        ]
        ..progress = progress
        ..statisticsValue = const LearningStatistics(
          environmentId: environmentId,
          savedItems: 5,
          distinctPracticedItems: 4,
          xpEarned: 80,
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localIdentityRuntimeProvider.overrideWithValue(true),
            sessionStoreProvider.overrideWithValue(_Store()..token = 'a' * 64),
            authRepositoryProvider.overrideWithValue(
              _Repository()..activeEnvironmentId = environmentId,
            ),
            learningRepositoryProvider.overrideWithValue(learning),
          ],
          child: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: LingoLensApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LocalHomePage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'local Switch selects the owned Environment and replaces Home',
      (tester) async {
        const en = '33333333-3333-4333-8333-333333333333';
        const zh = '44444444-4444-4444-8444-444444444444';
        LearningProgress snapshot(String id) => LearningProgress(
          environmentId: id,
          distinctItemsToday: 1,
          xpToday: 10,
          goalTarget: 10,
          pendingGoal: null,
          streakDays: 1,
          dueCount: 0,
          vocabularyTotal: 1,
        );
        LearningEnvironment item(String id, String code, bool active) =>
            LearningEnvironment(
              id: id,
              language: code,
              active: active,
              currentGoal: 10,
              pendingGoal: null,
              goalEtag: '"goal-1"',
              progress: snapshot(id),
            );
        final learning = _EmptyLearningRepository()
          ..items = [item(en, 'EN', true), item(zh, 'ZH', false)]
          ..progress = snapshot(en)
          ..statisticsValue = const LearningStatistics(
            environmentId: en,
            savedItems: 1,
            distinctPracticedItems: 1,
            xpEarned: 10,
          );
        learning.onSwitch = () {
          learning.items = [item(en, 'EN', false), item(zh, 'ZH', true)];
          learning.progress = snapshot(zh);
          learning.statisticsValue = const LearningStatistics(
            environmentId: zh,
            savedItems: 1,
            distinctPracticedItems: 1,
            xpEarned: 10,
          );
        };
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localIdentityRuntimeProvider.overrideWithValue(true),
              sessionStoreProvider.overrideWithValue(
                _Store()..token = 'a' * 64,
              ),
              authRepositoryProvider.overrideWithValue(
                _Repository()..activeEnvironmentId = en,
              ),
              learningRepositoryProvider.overrideWithValue(learning),
            ],
            child: const LingoLensApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(LocalHomePage), findsOneWidget);
        await tester.tap(find.byType(AppEnvironmentSwitchChip));
        await tester.pumpAndSettle();
        expect(find.byType(LocalSwitchEnvironmentPage), findsOneWidget);
        expect(find.byTooltip('Xóa môi trường học'), findsNWidgets(2));
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('local-environment-ZH')));
        await tester.pump();
        expect(
          tester
              .widget<ListTile>(
                find.byKey(const ValueKey('local-environment-ZH')),
              )
              .selected,
          isTrue,
        );
        await tester.tap(find.text('Chuyển môi trường'));
        await tester.pumpAndSettle();
        expect(learning.lastSwitchId, zh);
        final scopeContainer = ProviderScope.containerOf(
          tester.element(find.byType(LingoLensApp)),
        );
        expect(
          scopeContainer.read(learningScopeControllerProvider).phase,
          LearningPhase.ready,
        );
        expect(
          scopeContainer
              .read(appRouterProvider)
              .routeInformationProvider
              .value
              .uri
              .path,
          '/__local/home',
        );
        expect(find.byType(LocalHomePage), findsOneWidget);
        expect(find.textContaining('ZH Tiếng Trung'), findsOneWidget);
        await tester.binding.setSurfaceSize(const Size(320, 640));
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(() {
          tester.binding.setSurfaceSize(null);
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });
        await tester.pumpAndSettle();
        await tester.tap(find.byType(AppEnvironmentSwitchChip));
        await tester.pumpAndSettle();
        expect(find.byType(LocalSwitchEnvironmentPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('first confirmed E02 creation leaves Choose for real Home', (
      tester,
    ) async {
      const en = '33333333-3333-4333-8333-333333333333';
      final auth = _Repository();
      final learning = _EmptyLearningRepository()
        ..created = const CreatedEnvironment(en, 'EN', true);
      learning.onCreate = () {
        auth.activeEnvironmentId = en;
        final progress = LearningProgress(
          environmentId: en,
          distinctItemsToday: 0,
          xpToday: 0,
          goalTarget: 10,
          pendingGoal: null,
          streakDays: 0,
          dueCount: 0,
          vocabularyTotal: 0,
        );
        learning.items = [
          LearningEnvironment(
            id: en,
            language: 'EN',
            active: true,
            currentGoal: 10,
            pendingGoal: null,
            goalEtag: '"goal-1"',
            progress: progress,
          ),
        ];
        learning.progress = progress;
        learning.statisticsValue = const LearningStatistics(
          environmentId: en,
          savedItems: 0,
          distinctPracticedItems: 0,
          xpEarned: 0,
        );
      };
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localIdentityRuntimeProvider.overrideWithValue(true),
            sessionStoreProvider.overrideWithValue(_Store()..token = 'a' * 64),
            authRepositoryProvider.overrideWithValue(auth),
            learningRepositoryProvider.overrideWithValue(learning),
          ],
          child: const LingoLensApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LocalChooseLanguagePage), findsOneWidget);
      await tester.tap(find.text('Bắt đầu hành trình'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Asia/Ho_Chi_Minh');
      await tester.tap(find.text('Xác nhận và tạo'));
      await tester.pumpAndSettle();
      expect(learning.lastZone, 'Asia/Ho_Chi_Minh');
      expect(find.byType(LocalHomePage), findsOneWidget);
    });
  }
}

final class _EmptyLearningRepository implements LearningRepository {
  List<LearningEnvironment> items = [];
  LearningProgress? progress;
  LearningStatistics? statisticsValue;
  void Function()? onSwitch;
  String? lastSwitchId;
  CreatedEnvironment? created;
  void Function()? onCreate;
  String? lastZone;
  @override
  Future<List<LearningEnvironment>> listEnvironments() async => items;
  @override
  Future<CreatedEnvironment> createEnvironment({
    required String language,
    required int goal,
    String? confirmedLearningZone,
    required String idempotencyKey,
  }) async {
    lastZone = confirmedLearningZone;
    onCreate?.call();
    return created!;
  }

  @override
  Future<ActiveSelection> switchEnvironment(
    String environmentId,
    String expectedContextVersion,
  ) async {
    lastSwitchId = environmentId;
    onSwitch?.call();
    return ActiveSelection(environmentId, '1');
  }

  @override
  Future<GoalChange> changeGoal(
    String environmentId,
    int goal,
    String goalEtag,
  ) => throw UnimplementedError();
  @override
  Future<LearningProgress> overview(
    String environmentId,
    String contextVersion,
  ) async => progress!;
  @override
  Future<LearningStatistics> statistics(
    String environmentId,
    String contextVersion, {
    String range = 'overall',
  }) async => statisticsValue!;
}

final class _Store implements SessionStore {
  String? token;
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> writeToken(String value) async => token = value;
  @override
  Future<void> clearToken() async => token = null;
}

final class _Repository implements AuthRepository {
  int logoutCalls = 0;
  int currentSessionCalls = 0;
  bool? lastRememberMe;
  String? activeEnvironmentId;
  Object? logoutError;
  Object? currentError;
  @override
  Future<SessionContext> currentSession() async {
    currentSessionCalls++;
    if (currentError != null) throw currentError!;
    return SessionContext(
      accountId: '11111111-1111-4111-8111-111111111111',
      sessionId: '22222222-2222-4222-8222-222222222222',
      absoluteExpiresAt: DateTime.utc(2030),
      idleExpiresAt: DateTime.utc(2030),
      activeEnvironmentId: activeEnvironmentId,
      contextVersion: '0',
    );
  }

  @override
  Future<void> logout({required bool allDevices, required String token}) async {
    logoutCalls++;
    if (logoutError != null) throw logoutError!;
  }

  @override
  Future<IssuedSession> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    lastRememberMe = rememberMe;
    return IssuedSession(
      token: 'a' * 64,
      accountId: '11111111-1111-4111-8111-111111111111',
      sessionId: '22222222-2222-4222-8222-222222222222',
      absoluteExpiresAt: DateTime.utc(2030),
    );
  }
}
