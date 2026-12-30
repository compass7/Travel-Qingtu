import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/theme/qt_theme.dart';
import 'package:qingtu_app/features/assistant/presentation/screens/chat_screen.dart';
import 'package:qingtu_app/features/assistant/presentation/screens/confirm_screen.dart';
import 'package:qingtu_app/features/assistant/presentation/screens/voice_screen.dart';
import 'package:qingtu_app/features/auth/presentation/screens/login_screen.dart';
import 'package:qingtu_app/features/generation/presentation/screens/generation_screen.dart';
import 'package:qingtu_app/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:qingtu_app/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:qingtu_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:qingtu_app/features/trips/presentation/screens/home_screen.dart';
import 'package:qingtu_app/features/trips/presentation/screens/trip_detail_screen.dart';
import 'package:qingtu_app/features/trips/presentation/screens/trip_overview_screen.dart';

CustomTransitionPage<void> _fadePage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 340),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, widget) {
      return FadeTransition(opacity: animation, child: widget);
    },
  );
}

/// Declarative GoRouter covering all 11 screens (/splash, /login, /welcome, /, /profile, etc.).
GoRouter createQtRouter({required String initialLocation}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) => _fadePage(
          state: state,
          child: SplashScreen(
            replay: state.uri.queryParameters['replay'] == '1',
            demo: state.uri.queryParameters['demo'] == '1',
          ),
        ),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => _fadePage(
          state: state,
          child: LoginScreen(
            fromProfile: state.uri.queryParameters['from'] == 'profile',
          ),
        ),
      ),
      GoRoute(
        path: '/welcome',
        pageBuilder: (context, state) => _fadePage(
          state: state,
          child: const WelcomeScreen(),
        ),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/assistant/chat',
        builder: (context, state) => const ChatScreen(),
      ),
      GoRoute(
        path: '/assistant/voice',
        builder: (context, state) => const VoiceScreen(),
      ),
      GoRoute(
        path: '/assistant/confirm',
        builder: (context, state) => const ConfirmScreen(),
      ),
      GoRoute(
        path: '/generate/:jobId',
        builder: (context, state) => GenerationScreen(
          jobId: state.pathParameters['jobId']!,
          tripId: state.uri.queryParameters['tripId'],
        ),
      ),
      GoRoute(
        path: '/trips/:id',
        builder: (context, state) => TripDetailScreen(
          tripId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/trips/:id/overview',
        builder: (context, state) => TripOverviewScreen(
          tripId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
}

class QingTuApp extends StatelessWidget {
  const QingTuApp({
    required this.router,
    super.key,
  });

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '晴途 QingTu',
      debugShowCheckedModeBanner: false,
      theme: buildQtLightTheme(),
      routerConfig: router,
    );
  }
}
