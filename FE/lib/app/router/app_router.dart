import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/networking/backend_api_provider.dart';
import 'package:app_learning_language/features/community/presentation/pages/community_page.dart';
import 'package:app_learning_language/features/profile/presentation/pages/profile_page.dart';
import 'package:app_learning_language/features/profile/presentation/pages/local_profile_pages.dart';
import 'package:app_learning_language/features/profile/presentation/pages/theme_settings_page.dart';
import 'package:app_learning_language/features/community/presentation/pages/create_post_page.dart';
import 'package:app_learning_language/features/community/presentation/pages/create_study_group_page.dart';
import 'package:app_learning_language/features/community/presentation/pages/join_study_group_page.dart';
import 'package:app_learning_language/features/community/presentation/pages/study_friend_chat_page.dart';
import 'package:app_learning_language/features/community/presentation/pages/post_detail_page.dart';
import 'package:app_learning_language/features/community/presentation/preview/community_preview_fixtures.dart';
import 'package:app_learning_language/features/learning_environment/presentation/pages/choose_language_page.dart';
import 'package:app_learning_language/features/onboarding/presentation/pages/welcome_page.dart';
import 'package:app_learning_language/features/auth/presentation/pages/login_page.dart';
import 'package:app_learning_language/features/auth/presentation/pages/local_session_page.dart';
import 'package:app_learning_language/features/auth/presentation/pages/register_page.dart';
import 'package:app_learning_language/features/auth/presentation/registration_providers.dart';
import 'package:app_learning_language/features/learning_environment/presentation/learning_scope_controller.dart';
import 'package:app_learning_language/features/learning_environment/presentation/pages/local_learning_pages.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/app/router/local_auth_route_guard.dart';
import 'package:app_learning_language/features/camera/presentation/pages/ai_camera_page.dart';
import 'package:app_learning_language/features/camera/presentation/pages/local_camera_flow_page.dart';
import 'package:app_learning_language/features/vocabulary/presentation/pages/vocabulary_result_page.dart';
import 'package:app_learning_language/features/vocabulary/presentation/pages/vocabulary_library_page.dart';
import 'package:app_learning_language/features/vocabulary/presentation/pages/local_library_page.dart';
import 'package:app_learning_language/features/vocabulary/presentation/pages/local_vocabulary_detail_page.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_preview_fixtures.dart';
import 'package:app_learning_language/features/flashcard/presentation/pages/flashcard_page.dart';
import 'package:app_learning_language/features/flashcard/presentation/pages/local_study_page.dart';
import 'package:app_learning_language/features/flashcard/presentation/pages/local_study_history_page.dart';
import 'package:app_learning_language/features/flashcard/presentation/pages/local_quiz_page.dart';
import 'package:app_learning_language/features/home/presentation/pages/home_page.dart';
import 'package:app_learning_language/features/notifications/presentation/pages/notifications_page.dart';
import 'package:app_learning_language/features/notifications/presentation/pages/local_security_inbox_page.dart';
import 'package:app_learning_language/features/home/presentation/preview/home_preview_fixtures.dart';
import 'package:app_learning_language/features/learning_environment/presentation/pages/switch_environment_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final configurationIssue = ref.watch(localBackendStartupIssueProvider);
  if (configurationIssue != null) {
    final router = GoRouter(
      initialLocation: '/',
      redirect: (_, state) => state.uri.path == '/' ? null : '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cấu hình Backend chưa hợp lệ',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        const Text(
                          'Hãy đóng lần chạy hiện tại và khởi động lại bằng cấu hình local đúng. '
                          'Để kiểm thử Thông báo D13, dùng scripts/run-d13-notifications.ps1 trong thư mục FE.',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SelectableText(configurationIssue),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    ref.onDispose(router.dispose);
    return router;
  }
  const previewOptIn = bool.fromEnvironment(
    'LINGOLENS_ENABLE_UI_PREVIEW',
    defaultValue: false,
  );
  final previewEnabled = kDebugMode && previewOptIn;
  final localRuntimeEnabled =
      ref.watch(localIdentityRuntimeProvider) && !previewEnabled;
  final securityInbox =
      localRuntimeEnabled &&
      kDebugMode &&
      const bool.fromEnvironment('LINGOLENS_D11_TEST_INSTANCE') &&
      const bool.fromEnvironment('LINGOLENS_D13_NOTIFICATIONS');
  final router = GoRouter(
    initialLocation: previewEnabled ? '/__preview/choose-language' : '/',
    redirect: (context, state) => localRuntimeEnabled
        ? localAuthRedirect(
            state.uri.path,
            ref.read(authSessionControllerProvider),
            DateTime.now(),
            learning: ref.read(learningScopeControllerProvider),
            securityInbox: securityInbox,
          )
        : null,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => WelcomePage(
          onStartLearning: () => context.push('/register'),
          onLogin: () => context.push('/login'),
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => RegisterPage(
          localRepository: localRuntimeEnabled
              ? ref.read(registrationRepositoryProvider)
              : null,
          onLogin: () => context.push('/login'),
          onBack: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginPage(
          onVerified: localRuntimeEnabled
              ? () => context.go('/__local/session')
              : null,
          onBack: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
          onRegister: () => context.go('/register'),
        ),
      ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/session',
          builder: (context, state) => const LocalLearningGatePage(),
        ),
      if (securityInbox)
        GoRoute(
          path: '/__local/notifications',
          builder: (context, state) => const LocalSecurityInboxPage(),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/choose-language',
          builder: (context, state) => LocalChooseLanguagePage(
            initialLanguageCode: state.uri.queryParameters['language'],
          ),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/home',
          builder: (context, state) => const LocalHomePage(),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/profile',
          builder: (context, state) => const LocalProfilePage(),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/profile/settings',
          builder: (context, state) => const LocalProfileSettingsPage(),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/library',
          builder: (context, state) => const LocalLibraryPage(),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/camera',
          builder: (context, state) => const LocalCameraFlowPage(),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/flashcard',
          builder: (context, state) => LocalStudyPage(
            collectionId: state.uri.queryParameters['collectionId'],
          ),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/practice-history',
          builder: (context, state) => const LocalStudyHistoryPage(),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/quiz',
          builder: (context, state) => LocalQuizPage(
            collectionId: state.uri.queryParameters['collectionId'],
          ),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/vocabulary/:itemId',
          builder: (context, state) => LocalVocabularyDetailPage(
            itemId: state.pathParameters['itemId'] ?? '',
          ),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/switch-language',
          builder: (context, state) => const LocalSwitchEnvironmentPage(),
        ),
      if (localRuntimeEnabled)
        GoRoute(
          path: '/__local/reconnect',
          builder: (context, state) => const LocalReconnectPage(),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/choose-language',
          builder: (context, state) => ChooseLanguagePage(
            onBack: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/');
              }
            },
            onContinue: (languageCode, dailyGoalWords) {
              context.go(
                '/__preview/home/${languageCode.toLowerCase()}'
                '?goal=$dailyGoalWords',
              );
            },
          ),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/home/en',
          builder: (context, state) => _buildHomePreview(context, state, 'EN'),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/home/zh',
          builder: (context, state) => _buildHomePreview(context, state, 'ZH'),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/camera/en',
          builder: (context, state) =>
              _buildCameraPreview(context, state, 'EN'),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/camera/zh',
          builder: (context, state) =>
              _buildCameraPreview(context, state, 'ZH'),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/profile/:language',
          builder: (context, state) {
            final language =
                state.pathParameters['language']?.toUpperCase() ?? '';
            final goals = _PreviewGoals.fromQuery(
              state.uri.queryParameters,
              language,
            );
            return ProfilePage(
              languageCode: language,
              english: HomePreviewFixtures.english(
                dailyGoalWords: goals.english,
              ),
              chinese: HomePreviewFixtures.chinese(
                dailyGoalWords: goals.chinese,
              ),
              onSwitchEnvironment: (_) => context.push(
                '/__preview/switch-language/${language.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
              ),
              onHome: () => context.go(_homePreviewLocation(language, goals)),
              onLearning: () => context.push(
                '/__preview/library/${language.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
              ),
              onCommunity: () => context.push(
                '/__preview/community/${language.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
              ),
              onCamera: () => context.push(
                '/__preview/camera/${language.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
              ),
              onThemeSettings: () => context.push(
                '/__preview/profile/theme/${language.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
              ),
              onNotifications: () => context.push(
                '/__preview/notifications/${language.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
              ),
            );
          },
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/profile/theme/:language',
          builder: (context, state) => ThemeSettingsPage(
            onBack: () => context.canPop() ? context.pop() : context.go('/'),
          ),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/notifications/:language',
          builder: (context, state) => NotificationsPage(
            languageCode: state.pathParameters['language']?.toUpperCase() ?? '',
            onBack: () => context.canPop() ? context.pop() : context.go('/'),
          ),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/library/:language',
          builder: (context, state) {
            final language =
                state.pathParameters['language']?.toUpperCase() ?? '';
            final goals = _PreviewGoals.fromQuery(
              state.uri.queryParameters,
              language,
            );
            return VocabularyLibraryPage(
              languageCode: language,
              onFlashcard: () => context.push(
                '/__preview/flashcard/${language.toLowerCase()}/cup',
              ),
              onHome: () => context.go(_homePreviewLocation(language, goals)),
              onCommunity: () => context.push(
                '/__preview/community/${language.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
              ),
              onCamera: () => context.push(
                '/__preview/camera/${language.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
              ),
              onLanguageSelect: (selectedLanguage) => context.go(
                '/__preview/library/${selectedLanguage.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
              ),
              onProfile: () => context.push(
                '/__preview/profile/${language.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
              ),
              onNotifications: () => context.push(
                '/__preview/notifications/${language.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
              ),
            );
          },
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/vocabulary/:language/:objectId',
          builder: (context, state) {
            final languageCode =
                state.pathParameters['language']?.toUpperCase() ?? '';
            final objectId = state.pathParameters['objectId'] ?? '';
            return VocabularyResultPage(
              preview: VocabularyPreviewFixtures.find(languageCode, objectId),
              onFlashcard: () => context.push(
                '/__preview/flashcard/${languageCode.toLowerCase()}/$objectId',
              ),
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
            );
          },
        ),
      if (previewEnabled)
        for (final language in ['en', 'zh'])
          GoRoute(
            path: '/__preview/community/$language',
            builder: (context, state) => CommunityPage(
              languageCode: language.toUpperCase(),
              onProfile: (selectedLanguage) {
                final goals = _PreviewGoals.fromQuery(
                  state.uri.queryParameters,
                  language.toUpperCase(),
                );
                context.push(
                  '/__preview/profile/${selectedLanguage.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
                );
              },
              onLearning: (selectedLanguage) {
                final goals = _PreviewGoals.fromQuery(
                  state.uri.queryParameters,
                  language.toUpperCase(),
                );
                context.push(
                  '/__preview/library/${selectedLanguage.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
                );
              },
              onCreatePost: (selectedLanguage) => context.push(
                '/__preview/community/create/${selectedLanguage.toLowerCase()}',
              ),
              onCreateStudyGroup: (selectedLanguage) => context.push(
                '/__preview/community/group/create/${selectedLanguage.toLowerCase()}',
              ),
              onJoinStudyGroup: (selectedLanguage) => context.push(
                '/__preview/community/group/join/${selectedLanguage.toLowerCase()}',
              ),
              onMessageFriend: (selectedLanguage, friendId) => context.push(
                '/__preview/community/chat/${selectedLanguage.toLowerCase()}/$friendId',
              ),
              onPostDetail: (selectedLanguage, postId) => context.push(
                '/__preview/community/post/${selectedLanguage.toLowerCase()}/$postId',
              ),
              onNotifications: (selectedLanguage) {
                final goals = _PreviewGoals.fromQuery(
                  state.uri.queryParameters,
                  language.toUpperCase(),
                );
                context.push(
                  '/__preview/notifications/${selectedLanguage.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
                );
              },
              onCamera: (selectedLanguage) {
                final goals = _PreviewGoals.fromQuery(
                  state.uri.queryParameters,
                  language.toUpperCase(),
                );
                context.push(
                  '/__preview/camera/${selectedLanguage.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
                );
              },
              onHome: (selectedLanguage) {
                if (selectedLanguage.toLowerCase() == language &&
                    context.canPop()) {
                  context.pop();
                } else {
                  final goals = _PreviewGoals.fromQuery(
                    state.uri.queryParameters,
                    language.toUpperCase(),
                  );
                  context.go(_homePreviewLocation(selectedLanguage, goals));
                }
              },
            ),
          ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/community/post/:language/:postId',
          builder: (context, state) {
            final language =
                state.pathParameters['language']?.toUpperCase() ?? '';
            final id = state.pathParameters['postId'] ?? '';
            final posts = language == 'EN'
                ? CommunityPreviewFixtures.english
                : language == 'ZH'
                ? CommunityPreviewFixtures.chinese
                : <CommunityPostPreview>[];
            CommunityPostPreview? post;
            for (final candidate in posts) {
              if (candidate.id == id) post = candidate;
            }
            return PostDetailPage(
              languageCode: language,
              post: post,
              onBack: () => context.canPop() ? context.pop() : context.go('/'),
            );
          },
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/community/chat/:language/:friendId',
          builder: (context, state) => StudyFriendChatPage(
            languageCode: state.pathParameters['language']?.toUpperCase() ?? '',
            friendId: state.pathParameters['friendId'] ?? '',
            onBack: () => context.canPop() ? context.pop() : context.go('/'),
          ),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/community/group/join/:language',
          builder: (context, state) => JoinStudyGroupPage(
            languageCode: state.pathParameters['language']?.toUpperCase() ?? '',
            onClose: () => context.canPop() ? context.pop() : context.go('/'),
          ),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/community/group/create/:language',
          builder: (context, state) => CreateStudyGroupPage(
            languageCode: state.pathParameters['language']?.toUpperCase() ?? '',
            onBack: () => context.canPop() ? context.pop() : context.go('/'),
          ),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/community/create/:language',
          builder: (context, state) => CreatePostPage(
            languageCode: state.pathParameters['language']?.toUpperCase() ?? '',
            onClose: () => context.pop(),
          ),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/flashcard/:language/:objectId',
          builder: (context, state) {
            final languageCode =
                state.pathParameters['language']?.toUpperCase() ?? '';
            final objectId = state.pathParameters['objectId'] ?? '';
            return FlashcardPage(
              languageCode: languageCode == 'EN' || languageCode == 'ZH'
                  ? languageCode
                  : null,
              cards: VocabularyPreviewFixtures.forLanguage(languageCode),
              initialObjectId: objectId,
              onClose: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(
                    languageCode == 'EN' || languageCode == 'ZH'
                        ? '/__preview/home/${languageCode.toLowerCase()}'
                        : '/',
                  );
                }
              },
            );
          },
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/switch-language/en',
          builder: (context, state) =>
              _buildSwitchPreview(context, state, 'EN'),
        ),
      if (previewEnabled)
        GoRoute(
          path: '/__preview/switch-language/zh',
          builder: (context, state) =>
              _buildSwitchPreview(context, state, 'ZH'),
        ),
    ],
  );
  if (localRuntimeEnabled) {
    ref.listen(authSessionControllerProvider, (previous, next) {
      router.refresh();
    });
    ref.listen(learningScopeControllerProvider, (previous, next) {
      router.refresh();
    });
  }
  ref.onDispose(router.dispose);
  return router;
});

Widget _buildHomePreview(
  BuildContext context,
  GoRouterState state,
  String activeLanguageCode,
) {
  final goals = _PreviewGoals.fromQuery(
    state.uri.queryParameters,
    activeLanguageCode,
  );
  final isChinese = activeLanguageCode == 'ZH';
  final homeData = isChinese
      ? HomePreviewFixtures.chinese(dailyGoalWords: goals.chinese)
      : HomePreviewFixtures.english(dailyGoalWords: goals.english);
  return HomePage(
    data: homeData,
    onProfileOpen: () => context.push(
      '/__preview/profile/${activeLanguageCode.toLowerCase()}?goalEn=${goals.english}&goalZh=${goals.chinese}',
    ),
    onLearningOpen: () => context.push(
      '/__preview/library/${activeLanguageCode.toLowerCase()}'
      '?goalEn=${goals.english}&goalZh=${goals.chinese}',
    ),
    onCommunityOpen: () => context.push(
      '/__preview/community/${activeLanguageCode.toLowerCase()}'
      '?goalEn=${goals.english}&goalZh=${goals.chinese}',
    ),
    onCameraOpen: () => context.push(
      '/__preview/camera/${activeLanguageCode.toLowerCase()}'
      '?goalEn=${goals.english}&goalZh=${goals.chinese}',
    ),
    onSwitchEnvironment: () => context.push(
      '/__preview/switch-language/${activeLanguageCode.toLowerCase()}'
      '?goalEn=${goals.english}&goalZh=${goals.chinese}',
    ),
    onReviewTap: () => context.push(
      '/__preview/flashcard/${activeLanguageCode.toLowerCase()}'
      '/${homeData.reviewObjectId}',
    ),
    onNotificationsOpen: () => context.push(
      '/__preview/notifications/${activeLanguageCode.toLowerCase()}'
      '?goalEn=${goals.english}&goalZh=${goals.chinese}',
    ),
  );
}

Widget _buildCameraPreview(
  BuildContext context,
  GoRouterState state,
  String activeLanguageCode,
) {
  final goals = _PreviewGoals.fromQuery(
    state.uri.queryParameters,
    activeLanguageCode,
  );
  return AiCameraPage(
    languageCode: activeLanguageCode,
    onCreateVocabulary: (objectId) => context.push(
      '/__preview/vocabulary/${activeLanguageCode.toLowerCase()}/$objectId',
    ),
    onClose: () {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(_homePreviewLocation(activeLanguageCode, goals));
      }
    },
  );
}

Widget _buildSwitchPreview(
  BuildContext context,
  GoRouterState state,
  String activeLanguageCode,
) {
  final goals = _PreviewGoals.fromQuery(
    state.uri.queryParameters,
    activeLanguageCode,
  );
  final isChinese = activeLanguageCode == 'ZH';
  final active = isChinese
      ? HomePreviewFixtures.chinese(dailyGoalWords: goals.chinese)
      : HomePreviewFixtures.english(dailyGoalWords: goals.english);
  final other = isChinese
      ? HomePreviewFixtures.english(dailyGoalWords: goals.english)
      : HomePreviewFixtures.chinese(dailyGoalWords: goals.chinese);

  return SwitchEnvironmentPage(
    activeEnvironment: active,
    otherEnvironment: other,
    onClose: () {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(_homePreviewLocation(activeLanguageCode, goals));
      }
    },
    onConfirm: (languageCode) {
      if (languageCode == activeLanguageCode) return;
      context.go(_homePreviewLocation(languageCode, goals));
    },
  );
}

String _homePreviewLocation(String languageCode, _PreviewGoals goals) =>
    '/__preview/home/${languageCode.toLowerCase()}'
    '?goalEn=${goals.english}&goalZh=${goals.chinese}';

class _PreviewGoals {
  const _PreviewGoals({required this.english, required this.chinese});

  final int english;
  final int chinese;

  factory _PreviewGoals.fromQuery(
    Map<String, String> query,
    String activeLanguageCode,
  ) {
    final legacyGoal = _validPreviewGoal(query['goal']);
    final englishGoal =
        _validPreviewGoal(query['goalEn']) ??
        (activeLanguageCode == 'EN' ? legacyGoal : null) ??
        10;
    final chineseGoal =
        _validPreviewGoal(query['goalZh']) ??
        (activeLanguageCode == 'ZH' ? legacyGoal : null) ??
        10;
    return _PreviewGoals(english: englishGoal, chinese: chineseGoal);
  }
}

int? _validPreviewGoal(String? value) {
  final goal = int.tryParse(value ?? '');
  return const {5, 10, 20}.contains(goal) ? goal : null;
}
