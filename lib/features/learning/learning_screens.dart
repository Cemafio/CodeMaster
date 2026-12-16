import 'package:codemaster/features/signs/sign_quiz_generator.dart';
import 'package:codemaster/features/signs/sign_quiz_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_providers.dart';
import '../../core/state/progress_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/learning_models.dart';
import '../../shared/widgets/ui_components.dart';
import '../../shared/widgets/road_sign_artwork.dart';

class LearningScreen extends ConsumerWidget {
  const LearningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final categoriesState = ref.watch(categoriesProvider);
    final lessonsState = ref.watch(lessonsProvider);
    if (categoriesState.isLoading || lessonsState.isLoading) {
      return const Scaffold(
        body: LoadingState(message: 'Chargement des leçons…'),
      );
    }
    if (categoriesState.hasError || lessonsState.hasError) {
      return Scaffold(
        body: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Parcours indisponible',
          message: 'Le contenu local n’a pas pu être chargé.',
          actionLabel: 'Réessayer',
          onAction: () {
            ref.invalidate(categoriesProvider);
            ref.invalidate(lessonsProvider);
          },
        ),
      );
    }
    final categories = categoriesState.requireValue;
    final lessons = lessonsState.requireValue;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Votre parcours'),
        actions: [
          IconButton(
            onPressed: () => context.push('/signs'),
            icon: const Icon(Icons.signpost_outlined),
            tooltip: 'Bibliothèque des panneaux',
          ),
        ],
      ),
      body: PagePadding(
        child: ListView(
          children: [
            Text(
              'Chaque leçon vous rapproche d’une conduite plus sereine.',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppTheme.muted),
            ),
            const SizedBox(height: 12),
            const AppCard(
              color: Color(0xFFEAF4FF),
              child: Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    color: Color(0xFF4B83E6),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Les leçons sont créées par l’administrateur. Leur contenu doit être vérifié avant toute utilisation pédagogique.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF355577),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),
            if (lessons.isEmpty)
              AppCard(
                color: const Color(0xFFFFF3D7),
                child: Row(
                  children: [
                    const Icon(
                      Icons.edit_note_rounded,
                      color: Color(0xFFD69B22),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Le parcours est vide. Crée tes leçons et questions dans l’espace administrateur.',
                        style: TextStyle(fontSize: 12, height: 1.4),
                      ),
                    ),
                    if (ref.read(authSessionProvider).currentUser?.isAdmin ??
                        false)
                      IconButton(
                        onPressed: () => context.push('/admin'),
                        tooltip: 'Ouvrir l’administration',
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                  ],
                ),
              ),
            if (lessons.isEmpty) const SizedBox(height: 12),
            for (final category in categories) ...[
              _CategoryProgressCard(
                category: category,
                completed: (progress.lessonCounts[category.id] ?? 0)
                    .clamp(
                      0,
                      lessons
                          .where((lesson) => lesson.categoryId == category.id)
                          .length,
                    )
                    .toInt(),
                lessons: lessons
                    .where((lesson) => lesson.categoryId == category.id)
                    .toList(),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            const Center(child: DemoPill()),
          ],
        ),
      ),
    );
  }
}

class _CategoryProgressCard extends StatelessWidget {
  const _CategoryProgressCard({
    required this.category,
    required this.completed,
    required this.lessons,
  });
  final LearningCategory category;
  final int completed;
  final List<Lesson> lessons;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CategoryGlyph(category: category, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    category.subtitle,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            Text(
              '$completed/${lessons.length}',
              style: const TextStyle(
                color: AppTheme.muted,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        MiniProgress(
          value: lessons.isEmpty
              ? 0
              : (completed / lessons.length).clamp(0, 1).toDouble(),
          color: Color(category.colorValue),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 7,
          runSpacing: 8,
          children: [
            for (var index = 0; index < lessons.length; index++)
              _LessonNode(
                category: category,
                lesson: lessons[index],
                completed: completed,
                order: index + 1,
              ),
          ],
        ),
      ],
    ),
  );
}

class _LessonNode extends StatelessWidget {
  const _LessonNode({
    required this.category,
    required this.lesson,
    required this.order,
    required this.completed,
  });
  final LearningCategory category;
  final Lesson lesson;
  final int order;
  final int completed;

  @override
  Widget build(BuildContext context) {
    final isComplete = order <= completed;
    final isAvailable = order == completed + 1;
    final isLocked = !isComplete && !isAvailable;
    final color = isComplete
        ? AppTheme.green
        : (isAvailable ? Color(category.colorValue) : const Color(0xFFE5E9E6));
    return Tooltip(
      message: isLocked
          ? 'Terminez l’étape ${order - 1} pour débloquer celle-ci'
          : lesson.title,
      child: InkWell(
        onTap: isLocked
            ? null
            : () => context.push('/quiz/${category.id}?lessonId=${lesson.id}'),
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withValues(alpha: isLocked ? 1 : .13),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: color.withValues(alpha: isAvailable ? .45 : 0),
            ),
          ),
          child: Icon(
            isComplete
                ? Icons.check_rounded
                : (isLocked
                      ? Icons.lock_outline_rounded
                      : Icons.play_arrow_rounded),
            color: isLocked ? const Color(0xFFA8B1AC) : color,
            size: 21,
          ),
        ),
      ),
    );
  }
}

class RoadSignsScreen extends ConsumerStatefulWidget {
  const RoadSignsScreen({super.key});

  @override
  ConsumerState<RoadSignsScreen> createState() => _RoadSignsScreenState();
}

class _RoadSignsScreenState extends ConsumerState<RoadSignsScreen> {
  String _selected = 'Tous';

  @override
  Widget build(BuildContext context) {
    final signsState = ref.watch(roadSignsProvider);
    if (signsState.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Panneaux de signalisation')),
        body: const LoadingState(message: 'Chargement des panneaux…'),
      );
    }
    if (signsState.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('Panneaux de signalisation')),
        body: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Bibliothèque indisponible',
          message: 'Les panneaux n’ont pas pu être chargés.',
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(roadSignsProvider),
        ),
      );
    }
    final signs = signsState.requireValue;
    final filters = ['Tous', ...signs.map((sign) => sign.category).toSet()];
    final selectedCategory = filters.contains(_selected) ? _selected : 'Tous';
    final filtered = signs
        .where(
          (sign) =>
              selectedCategory == 'Tous' || sign.category == selectedCategory,
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Panneaux de signalisation')),
      body: PagePadding(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Panneaux enregistrés dans la bibliothèque locale.',
              style: TextStyle(color: AppTheme.muted),
            ),
            const SizedBox(height: 13),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final filter in filters)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: selectedCategory == filter,
                        onSelected: (_) => setState(() => _selected = filter),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 13),
            Expanded(
              child: filtered.isEmpty
                  ? const EmptyState(
                      icon: Icons.traffic_rounded,
                      title: 'Aucun panneau pour le moment',
                      message:
                          'Les panneaux ajoutés par l’administrateur apparaîtront ici.',
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _SignCard(sign: filtered[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignCard extends StatelessWidget {
  const _SignCard({required this.sign});
  final RoadSign sign;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: Color(sign.colorValue).withValues(alpha: .08),
            borderRadius: BorderRadius.circular(19),
          ),
          alignment: Alignment.center,
          child: RoadSignArtwork(
            kind: sign.kind,
            size: 60,
            semanticLabel: sign.name,
            imageBytes: sign.imageBytes,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      sign.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    sign.category.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 9,
                      letterSpacing: .5,
                      color: AppTheme.muted,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(sign.meaning, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 7),
              Text(
                sign.explanation,
                style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
