import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/progress_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/mock/demo_content.dart';
import '../../shared/widgets/ui_components.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final minutes = progress.learningSeconds ~/ 60;
    return Scaffold(
      appBar: AppBar(title: const Text('Vos statistiques')),
      body: PagePadding(
        child: ListView(
          children: [
            Text(
              'Un petit pas chaque jour fait la différence.',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppTheme.muted),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.23,
              children: [
                _StatCard(
                  icon: Icons.quiz_rounded,
                  value: '${progress.answered}',
                  label: 'Questions répondues',
                  color: const Color(0xFF4B83E6),
                ),
                _StatCard(
                  icon: Icons.check_circle_rounded,
                  value: '${progress.correct}',
                  label: 'Bonnes réponses',
                  color: AppTheme.green,
                ),
                _StatCard(
                  icon: Icons.track_changes_rounded,
                  value: '${(progress.accuracy * 100).round()}%',
                  label: 'Taux de réussite',
                  color: const Color(0xFFE9769A),
                ),
                _StatCard(
                  icon: Icons.bolt_rounded,
                  value: '${progress.xp}',
                  label: 'XP cumulés',
                  color: const Color(0xFFE7A029),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AppCard(
              child: Row(
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF4FF),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.schedule_rounded,
                      color: Color(0xFF4B83E6),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Temps d’apprentissage',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(
                    minutes < 60
                        ? '$minutes min'
                        : '${minutes ~/ 60} h ${minutes % 60} min',
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 23),
            const SectionTitle('Progression par thème'),
            const SizedBox(height: 9),
            AppCard(
              child: Column(
                children: [
                  for (var index = 0; index < categories.length; index++) ...[
                    _CategoryStat(
                      categoryIndex: index,
                      mastered: progress.masteredIds,
                      completedLessons:
                          progress.lessonCounts[categories[index].id] ?? 0,
                    ),
                    if (index < categories.length - 1)
                      const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 13),
            const Center(child: DemoPill()),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => AppCard(
    color: color.withValues(alpha: .08),
    padding: const EdgeInsets.all(15),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(icon, color: color, size: 22),
        Text(
          value,
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.muted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _CategoryStat extends StatelessWidget {
  const _CategoryStat({
    required this.categoryIndex,
    required this.mastered,
    required this.completedLessons,
  });
  final int categoryIndex;
  final List<String> mastered;
  final int completedLessons;

  @override
  Widget build(BuildContext context) {
    final category = categories[categoryIndex];
    final count = mastered
        .where((id) => id.startsWith('${category.id}-'))
        .length;
    return Row(
      children: [
        CategoryGlyph(category: category, size: 38),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      category.title,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '$count/10 maîtrisées',
                    style: const TextStyle(fontSize: 10, color: AppTheme.muted),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              MiniProgress(
                value: count / 10,
                color: Color(category.colorValue),
                height: 6,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$completedLessons/5',
          style: const TextStyle(
            fontSize: 10,
            color: AppTheme.muted,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
