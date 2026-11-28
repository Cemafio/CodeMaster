import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/router/app_router.dart';
import 'core/state/app_providers.dart';
import 'core/state/progress_controller.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/local_database.dart';
import 'data/repositories/progress_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CodeMasterBootstrap());
}

class CodeMasterBootstrap extends StatefulWidget {
  const CodeMasterBootstrap({super.key});

  @override
  State<CodeMasterBootstrap> createState() => _CodeMasterBootstrapState();
}

class _CodeMasterBootstrapState extends State<CodeMasterBootstrap> {
  static const _emptyCourseProgressResetKey =
      'codemaster.progress.reset.empty_lessons.v1';
  late Future<_BootstrapData> _startup;

  @override
  void initState() {
    super.initState();
    _startup = _loadApp();
  }

  Future<_BootstrapData> _loadApp() async {
    final startupClock = Stopwatch()..start();
    try {
      final preferences = await SharedPreferences.getInstance();
      final database = await LocalDatabase.open();
      final resetWasApplied =
          preferences.getBool(_emptyCourseProgressResetKey) ?? false;
      if (database.didClearTrainingContent || !resetWasApplied) {
        await resetCourseProgress(preferences);
        await preferences.setBool(_emptyCourseProgressResetKey, true);
      }
      final restoredUser = await database.restoreSession(preferences);
      final repository = SharedPreferencesProgressRepository(
        preferences,
        accountScope: restoredUser == null || restoredUser.id == 1
            ? null
            : 'user_${restoredUser.id}',
      );
      final progress = await repository.load();
      final authSession = AuthSession(
        database: database,
        preferences: preferences,
        initialUser: restoredUser,
        onboardingDone: progress.onboardingDone,
      );
      return _BootstrapData(
        repository: repository,
        progress: progress,
        database: database,
        authSession: authSession,
      );
    } finally {
      const minimumSplashDuration = Duration(seconds: 4);
      final remaining = minimumSplashDuration - startupClock.elapsed;
      if (remaining > Duration.zero) {
        await Future<void>.delayed(remaining);
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_BootstrapData>(
    future: _startup,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return MaterialApp(
          title: 'CodeMaster',
          theme: AppTheme.light,
          home: StartupErrorScreen(
            onRetry: () => setState(() => _startup = _loadApp()),
          ),
        );
      }
      if (!snapshot.hasData) {
        return MaterialApp(
          title: 'CodeMaster',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: const LaunchSplashScreen(),
        );
      }
      final data = snapshot.data!;
      return CodeMasterApp(
        repository: data.repository,
        initialProgress: data.progress,
        database: data.database,
        authSession: data.authSession,
      );
    },
  );
}

class _BootstrapData {
  const _BootstrapData({
    required this.repository,
    required this.progress,
    required this.database,
    required this.authSession,
  });

  final SharedPreferencesProgressRepository repository;
  final UserProgress progress;
  final LocalDatabase database;
  final AuthSession authSession;
}

class LaunchSplashScreen extends StatelessWidget {
  const LaunchSplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF102E27), Color(0xFF195B43), Color(0xFF25845D)],
          stops: [0, .58, 1],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned(right: -86, top: 92, child: _SplashOrbit(size: 270)),
          const Positioned(
            left: -112,
            bottom: 85,
            child: _SplashOrbit(size: 320),
          ),
          Positioned.fill(child: CustomPaint(painter: _SplashRoadPainter())),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 22, 28, 26),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.route_rounded,
                          color: Color(0xFFB9F0CE),
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'CODEMASTER',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .1),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .12),
                          ),
                        ),
                        child: const Text(
                          'DÉMO',
                          style: TextStyle(
                            color: Color(0xFFFFD980),
                            fontWeight: FontWeight.w900,
                            fontSize: 10,
                            letterSpacing: .8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(flex: 2),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: .82, end: 1),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutBack,
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        color: const Color(0xFFB9F0CE).withValues(alpha: .13),
                        borderRadius: BorderRadius.circular(34),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .17),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF9FE8BB,
                            ).withValues(alpha: .12),
                            blurRadius: 45,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.directions_car_filled_rounded,
                        size: 58,
                        color: Color(0xFFFFD980),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  const Text(
                    'CodeMaster',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 31,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.7,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    'Réviser, comprendre, prendre la route.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .73),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(flex: 2),
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: Color(0xFFB9F0CE),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Préparation de votre parcours…',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .82),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    'LEÇONS  ·  PROGRESSION  ·  RÉVISIONS',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .42),
                      fontSize: 9,
                      letterSpacing: 1.05,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class StartupErrorScreen extends StatelessWidget {
  const StartupErrorScreen({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 42,
              color: AppTheme.green,
            ),
            const SizedBox(height: 14),
            Text(
              'Impossible de préparer l’application',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Vérifiez le stockage local puis réessayez.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    ),
  );
}

class _SplashOrbit extends StatelessWidget {
  const _SplashOrbit({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white.withValues(alpha: .055), width: 1),
    ),
  );
}

class _SplashRoadPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final path = Path()
      ..moveTo(size.width * 1.02, size.height * .30)
      ..cubicTo(
        size.width * .70,
        size.height * .38,
        size.width * .94,
        size.height * .53,
        size.width * .70,
        size.height * .68,
      )
      ..cubicTo(
        size.width * .46,
        size.height * .82,
        size.width * .60,
        size.height * .91,
        size.width * .35,
        size.height * 1.04,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: .045)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 40
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: .20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
    final metrics = path.computeMetrics().toList(growable: false);
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final dashPaint = Paint()
      ..color = const Color(0xFFB9F0CE).withValues(alpha: .6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (var distance = 10.0; distance < metric.length; distance += 25) {
      canvas.drawPath(
        metric.extractPath(distance, (distance + 10).clamp(0, metric.length)),
        dashPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CodeMasterApp extends StatelessWidget {
  CodeMasterApp({
    super.key,
    required this.repository,
    required this.initialProgress,
    required this.database,
    required this.authSession,
  }) : _router = createRouter(authSession: authSession);

  final SharedPreferencesProgressRepository repository;
  final UserProgress initialProgress;
  final LocalDatabase database;
  final AuthSession authSession;
  final GoRouter _router;

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [
      localDatabaseProvider.overrideWithValue(database),
      authSessionProvider.overrideWithValue(authSession),
      progressRepositoryProvider.overrideWithValue(repository),
      progressProvider.overrideWith(
        (ref) => ProgressController(repository, initialProgress),
      ),
    ],
    child: MaterialApp.router(
      title: 'CodeMaster',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: _router,
    ),
  );
}
