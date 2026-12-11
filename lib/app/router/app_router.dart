import 'package:app_learning_language/features/onboarding/presentation/pages/welcome_page.dart';
import 'package:app_learning_language/features/auth/presentation/pages/register_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) =>
            WelcomePage(onStartLearning: () => context.push('/register')),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => RegisterPage(
          onBack: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
