import 'package:app_learning_language/features/onboarding/presentation/pages/welcome_page.dart';
import 'package:app_learning_language/features/auth/presentation/pages/login_page.dart';
import 'package:app_learning_language/features/auth/presentation/pages/register_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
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
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
