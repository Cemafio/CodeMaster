import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_providers.dart';
import '../../core/state/progress_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/mock/demo_content.dart';
import '../../data/models/learning_models.dart';
import '../../data/repositories/progress_repository.dart';
import '../../shared/widgets/road_sign_artwork.dart';
import '../../shared/widgets/ui_components.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final primary = categories.first;
    final lessonsState = ref.watch(lessonsProvider);
    if (lessonsState.isLoading) {
      return const Scaffold(
        body: LoadingState(message: 'Chargement de ton parcours…'),
      );
    }
    if (lessonsState.hasError) {
      return Scaffold(
        body: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Parcours indisponible',
          message: 'Le contenu local n’a pas pu être chargé.',
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(lessonsProvider),
        ),
      );
    }
    final lessons = lessonsState.requireValue;
    final categoryLessons = lessons
        .where((lesson) => lesson.categoryId == primary.id)
        .toList();
    final completed = (progress.lessonCounts[primary.id] ?? 0)
        .clamp(0, categoryLessons.length)
        .toInt();
    final nextLesson = completed < categoryLessons.length
        ? categoryLessons[completed]
        : null;
    final questionState = nextLesson == null
        ? null
        : ref.watch(
            lessonQuestionsProvider((
              categoryId: primary.id,
              lessonId: nextLesson.id,
            )),
          );
    final questionCount = questionState?.valueOrNull?.length ?? 0;
    final isAdmin =
        ref.watch(authSessionProvider).currentUser?.isAdmin ?? false;
    final dailyRatio = (progress.dailyCorrect / progress.dailyGoal).clamp(
      0.0,
      1.0,
    );

    return Scaffold(
      body: PagePadding(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BONJOUR 👋',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: AppTheme.muted,
                                letterSpacing: 1.2,
                                fontSize: 10,
                              ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Salut, ${progress.nickname}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(
                    onTap: () => context.go('/profile'),
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE4F5EA), Color(0xFFD2EDDC)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: AppTheme.green,
                        size: 25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 19)),
            SliverToBoxAdapter(child: _ProgressHero(progress: progress)),
            const SliverToBoxAdapter(child: SizedBox(height: 17)),
            SliverToBoxAdapter(
              child: _DailyGoalCard(progress: progress, ratio: dailyRatio),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverToBoxAdapter(
              child: Row(
                children: [
                  const Expanded(child: SectionTitle('Reprendre le parcours')),
                  Text(
                    '${progress.correct} bonnes réponses',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 10)),
            SliverToBoxAdapter(
              child: _NextLessonCard(
                category: primary,
                lesson: nextLesson,
                completed: completed,
                totalLessons: categoryLessons.length,
                questionCount: questionCount,
                questionLoading: questionState?.isLoading ?? false,
                questionError: questionState?.hasError ?? false,
                isAdmin: isAdmin,
                onTap: nextLesson == null
                    ? () => context.go(isAdmin ? '/admin' : '/learn')
                    : () => context.push(
                        '/quiz/${primary.id}?lessonId=${nextLesson.id}',
                      ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverToBoxAdapter(
              child: SectionTitle(
                'Explorer les thèmes',
                action: 'Tout voir',
                onTap: () => context.go('/learn'),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 10)),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    return _TopicCard(
                      category: category,
                      onTap: () => context.push('/quiz/${category.id}'),
                    );
                  },
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 22)),
            SliverToBoxAdapter(
              child: InkWell(
                onTap: () => context.push('/simulation'),
                borderRadius: BorderRadius.circular(24),
                child: AppCard(
                  color: const Color(0xFFEAF4FF),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD8E9FF),
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: const Icon(
                          Icons.timer_rounded,
                          color: Color(0xFF4B83E6),
                          size: 29,
                        ),
                      ),
                      const SizedBox(width: 13),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Simulation d’examen',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Jusqu’à 10 questions · 15 s chacune · badge à 80 %',
                              style: TextStyle(
                                color: AppTheme.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Color(0xFF4B83E6),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            SliverToBoxAdapter(
              child: InkWell(
                onTap: () => context.push('/signs'),
                borderRadius: BorderRadius.circular(24),
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0E9),
                          borderRadius: BorderRadius.circular(17),
                        ),
                        alignment: Alignment.center,
                        child: const RoadSignArtwork(
                          kind: RoadSignKind.stop,
                          size: 43,
                          semanticLabel: 'Panneau STOP',
                        ),
                      ),
                      const SizedBox(width: 13),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bibliothèque des panneaux',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            SizedBox(height: 4),
                            Text(
                              '10 repères à reconnaître',
                              style: TextStyle(
                                color: AppTheme.muted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: AppTheme.green,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 15)),
            const SliverToBoxAdapter(child: Center(child: DemoPill())),
            const SliverToBoxAdapter(child: SizedBox(height: 6)),
          ],
        ),
      ),
    );
  }
}

class _ProgressHero extends StatelessWidget {
  const _ProgressHero({required this.progress});
  final UserProgress progress;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF143D30), Color(0xFF176849), Color(0xFF20835C)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(28),
      boxShadow: [
        BoxShadow(
          color: AppTheme.green.withValues(alpha: .17),
          blurRadius: 26,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Stack(
      children: [
        Positioned(
          right: -7,
          top: 0,
          bottom: 0,
          width: 132,
          child: CustomPaint(painter: _HeroRoadPainter()),
        ),
        Positioned(
          right: 28,
          bottom: 34,
          child: Transform.rotate(
            angle: -.24,
            child: const Icon(
              Icons.directions_car_filled_rounded,
              color: Color(0xFFFFD980),
              size: 31,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(19, 18, 19, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _HeroChip(
                    icon: Icons.bolt_rounded,
                    label: '${progress.xp} XP',
                    color: const Color(0xFFFFD980),
                  ),
                  const SizedBox(width: 7),
                  _HeroChip(
                    icon: Icons.favorite_rounded,
                    label: '${progress.hearts}',
                    color: const Color(0xFFFFA0A8),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.local_fire_department_rounded,
                    size: 18,
                    color: const Color(0xFFFFB763).withValues(alpha: .95),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${progress.streak} j',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: 225,
                child: Text(
                  'Un bon réflexe\nà la fois.',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontSize: 25,
                    height: 1.05,
                    letterSpacing: -.4,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Continue ton parcours et gagne de l’XP.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .74),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Icon(
                    Icons.stars_rounded,
                    color: Color(0xFFFFD980),
                    size: 17,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'NIVEAU ${progress.level}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .7,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MiniProgress(
                      value: (progress.xp % 100) / 100,
                      color: const Color(0xFFB9F0CE),
                      height: 6,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '${progress.xp % 100}/100',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .75),
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({
    required this.icon,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .11),
      border: Border.all(color: Colors.white.withValues(alpha: .06)),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _HeroRoadPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .85, -8)
      ..cubicTo(
        size.width * .12,
        size.height * .23,
        size.width * 1.08,
        size.height * .38,
        size.width * .62,
        size.height * .58,
      )
      ..cubicTo(
        size.width * .15,
        size.height * .78,
        size.width * .95,
        size.height * .86,
        size.width * .65,
        size.height + 8,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: .09)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 52
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF0F3529).withValues(alpha: .47)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 44
        ..strokeCap = StrokeCap.round,
    );
    final metric = path.computeMetrics().first;
    final dashes = Paint()
      ..color = Colors.white.withValues(alpha: .48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var distance = 8.0; distance < metric.length; distance += 27) {
      canvas.drawPath(
        metric.extractPath(
          distance,
          (distance + 12).clamp(0, metric.length).toDouble(),
        ),
        dashes,
      );
    }
    canvas.drawCircle(
      Offset(size.width * .79, size.height * .23),
      7,
      Paint()..color = const Color(0xFFFFD980),
    );
    canvas.drawCircle(
      Offset(size.width * .28, size.height * .72),
      5,
      Paint()..color = const Color(0xFFB9F0CE),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard({required this.progress, required this.ratio});
  final UserProgress progress;
  final double ratio;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE4F5EA), Color(0xFFEAF3FF)],
            ),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.flag_rounded,
            color: AppTheme.green,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Objectif du jour',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                ratio >= 1
                    ? 'Objectif atteint, bravo !'
                    : 'Encore ${math.max(0, progress.dailyGoal - progress.dailyCorrect)} bonnes réponses',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 9),
              MiniProgress(value: ratio, height: 6),
            ],
          ),
        ),
        const SizedBox(width: 13),
        SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: ratio,
                  strokeWidth: 4,
                  strokeCap: StrokeCap.round,
                  backgroundColor: const Color(0xFFE7EEE9),
                  color: AppTheme.green,
                ),
              ),
              Text(
                '${progress.dailyCorrect}/${progress.dailyGoal}',
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.navy,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _NextLessonCard extends StatelessWidget {
  const _NextLessonCard({
    required this.category,
    required this.lesson,
    required this.completed,
    required this.totalLessons,
    required this.questionCount,
    required this.questionLoading,
    required this.questionError,
    required this.isAdmin,
    required this.onTap,
  });
  final LearningCategory category;
  final Lesson? lesson;
  final int completed;
  final int totalLessons;
  final int questionCount;
  final bool questionLoading;
  final bool questionError;
  final bool isAdmin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final estimatedMinutes = math.max(1, (questionCount * 18 / 60).ceil());
    final detail = totalLessons == 0
        ? (isAdmin
              ? 'Ajoute des leçons depuis ton espace admin.'
              : 'Les premières leçons seront bientôt disponibles.')
        : (lesson == null
              ? 'Retrouve tes leçons dans le parcours.'
              : (questionLoading
                    ? 'Chargement des questions…'
                    : (questionError
                          ? 'Impossible de charger cette leçon.'
                          : (questionCount == 0
                                ? 'Ajoute les questions à cette leçon depuis l’espace admin.'
                                : '$questionCount question${questionCount == 1 ? '' : 's'} · environ $estimatedMinutes min'))));
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 62,
              height: 68,
              decoration: BoxDecoration(
                color: Color(category.colorValue).withValues(alpha: .09),
                borderRadius: BorderRadius.circular(19),
              ),
              child: Center(child: CategoryGlyph(category: category, size: 47)),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    totalLessons == 0
                        ? 'PARCOURS À CRÉER'
                        : (lesson == null
                              ? 'PARCOURS TERMINÉ'
                              : 'PROCHAINE LEÇON'),
                    style: TextStyle(
                      color: Color(category.colorValue),
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .8,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    lesson?.title ??
                        (totalLessons == 0
                            ? 'Aucune leçon créée'
                            : 'Bravo, tout est terminé !'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 5),
                  if (totalLessons > 0)
                    Row(
                      children: [
                        Expanded(
                          child: MiniProgress(
                            value: completed / totalLessons,
                            color: Color(category.colorValue),
                            height: 5,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          '$completed/$totalLessons',
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppTheme.muted, fontSize: 10),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 9),
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: AppTheme.green,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({required this.category, required this.onTap});
  final LearningCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 132,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(21),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: const Color(0xFFE8EEEA)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CategoryGlyph(category: category, size: 39),
            const Spacer(),
            Text(
              category.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    ),
  );
}
