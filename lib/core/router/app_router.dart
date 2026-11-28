import 'package:go_router/go_router.dart';

import '../../data/repositories/local_database.dart';
import '../../features/auth/auth_screen.dart';
import '../../features/admin/admin_screen.dart';
import '../../features/home/app_shell.dart';
import '../../features/home/home_screen.dart';
import '../../features/learning/learning_screens.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/quiz/quiz_screens.dart';
import '../../features/revision/revision_screen.dart';
import '../../features/statistics/statistics_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/simulation/simulation_screen.dart';

GoRouter createRouter({required AuthSession authSession}) => GoRouter(
  initialLocation: authSession.currentUser == null
      ? '/auth'
      : (authSession.onboardingDone ? '/home' : '/onboarding'),
  refreshListenable: authSession,
  redirect: (context, state) {
    final user = authSession.currentUser;
    if (user == null) return state.matchedLocation == '/auth' ? null : '/auth';
    if (state.matchedLocation == '/auth') {
      return authSession.onboardingDone ? '/home' : '/onboarding';
    }
    if (state.matchedLocation.startsWith('/admin') && !user.isAdmin) {
      return '/home';
    }
    return null;
  },
  routes: [
    GoRoute(path: '/auth', builder: (context, state) => const AuthScreen()),
    GoRoute(path: '/admin', builder: (context, state) => const AdminScreen()),
    GoRoute(
      path: '/admin/lesson/:lessonId/questions',
      builder: (context, state) =>
          LessonQuestionsScreen(lessonId: state.pathParameters['lessonId']!),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    ShellRoute(
      builder: (context, state, child) => AppShell(child: child),
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/learn',
          builder: (context, state) => const LearningScreen(),
        ),
        GoRoute(
          path: '/review',
          builder: (context, state) => const RevisionScreen(),
        ),
        GoRoute(
          path: '/stats',
          builder: (context, state) => const StatisticsScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/signs',
      builder: (context, state) => const RoadSignsScreen(),
    ),
    GoRoute(
      path: '/simulation',
      builder: (context, state) => const SimulationScreen(),
    ),
    GoRoute(
      path: '/quiz/:categoryId',
      builder: (context, state) => QuizScreen(
        categoryId: state.pathParameters['categoryId']!,
        reviewOnly: state.uri.queryParameters['review'] == 'true',
        lessonId: state.uri.queryParameters['lessonId'],
      ),
    ),
    GoRoute(
      path: '/result',
      builder: (context, state) =>
          QuizResultScreen(summary: state.extra! as QuizSummary),
    ),
  ],
);
