import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/progress_controller.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/ui_components.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _page = 0;

  static const _slides = [
    (
      icon: Icons.directions_car_filled_rounded,
      color: Color(0xFF25845D),
      title: 'Le Code, à votre rythme',
      body:
          'Comprenez les panneaux et les situations de la route avec des leçons courtes.',
    ),
    (
      icon: Icons.bolt_rounded,
      color: Color(0xFFF2A53B),
      title: 'Apprenez en pratiquant',
      body:
          'Répondez à des questions, gagnez de l’XP et avancez étape par étape.',
    ),
    (
      icon: Icons.insights_rounded,
      color: Color(0xFF4B83E6),
      title: 'Voyez vos progrès',
      body:
          'Retrouvez vos erreurs et observez vos acquis au fil de vos révisions.',
    ),
  ];

  void _finish() {
    ref.read(progressProvider.notifier).finishOnboarding();
    ref.read(authSessionProvider).notifySessionChanged(onboardingDone: true);
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_page];
    return Scaffold(
      body: PagePadding(
        child: Column(
          children: [
            Row(
              children: [
                const Text(
                  'Code',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: AppTheme.navy,
                  ),
                ),
                Text(
                  'Master',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: AppTheme.green,
                  ),
                ),
                const Spacer(),
                const DemoPill(),
              ],
            ),
            const Spacer(flex: 2),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: Container(
                key: ValueKey(_page),
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  color: slide.color.withValues(alpha: .12),
                  shape: BoxShape.circle,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(slide.icon, size: 110, color: slide.color),
                    Positioned(
                      right: 24,
                      top: 36,
                      child: Icon(
                        Icons.star_rounded,
                        size: 30,
                        color: const Color(0xFFF2A53B).withValues(alpha: .8),
                      ),
                    ),
                    Positioned(
                      left: 26,
                      bottom: 42,
                      child: Icon(
                        Icons.circle,
                        size: 14,
                        color: slide.color.withValues(alpha: .55),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 50),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Column(
                key: ValueKey('copy$_page'),
                children: [
                  Text(
                    slide.title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    slide.body,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: index == _page ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: index == _page
                        ? AppTheme.green
                        : const Color(0xFFD8E0DB),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
            const Spacer(flex: 2),
            ElevatedButton(
              onPressed: () {
                if (_page == 2) {
                  _finish();
                } else {
                  setState(() => _page++);
                }
              },
              child: Text(_page == 2 ? 'Commencer' : 'Continuer'),
            ),
            if (_page < 2)
              TextButton(onPressed: _finish, child: const Text('Passer')),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
