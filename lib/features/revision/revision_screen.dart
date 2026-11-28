import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_providers.dart';
import '../../core/state/progress_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/ui_components.dart';

class RevisionScreen extends ConsumerWidget {
  const RevisionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wrongIds = ref.watch(progressProvider).wrongIds;
    final questionState = ref.watch(allQuestionsProvider);
    final categoryState = ref.watch(categoriesProvider);
    if (questionState.isLoading || categoryState.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (questionState.hasError || categoryState.hasError) {
      return const Scaffold(
        body: Center(child: Text('Impossible de charger les révisions.')),
      );
    }
    final questionBank = questionState.requireValue;
    final categories = categoryState.requireValue;
    final wrongQuestions = questionBank
        .where((question) => wrongIds.contains(question.id))
        .toList();
    final grouped = {
      for (final category in categories)
        category.id: wrongQuestions
            .where((question) => question.categoryId == category.id)
            .length,
    };
    final availableGroups = categories
        .where((category) => (grouped[category.id] ?? 0) > 0)
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Révision des erreurs')),
      body: PagePadding(
        child: wrongQuestions.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE5F4EB),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: AppTheme.green,
                        size: 45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Tout est à jour !',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Les erreurs rencontrées apparaîtront ici pour vous aider à les maîtriser.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () => context.go('/learn'),
                      icon: const Icon(Icons.route_rounded),
                      label: const Text('Explorer les leçons'),
                    ),
                  ],
                ),
              )
            : ListView(
                children: [
                  Text(
                    'Les questions ratées restent ici jusqu’à ce que vous y répondiez correctement.',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: AppTheme.muted),
                  ),
                  const SizedBox(height: 15),
                  AppCard(
                    color: const Color(0xFFFFEFEA),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.refresh_rounded,
                          color: Color(0xFFE87863),
                          size: 24,
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            '${wrongQuestions.length} question${wrongQuestions.length == 1 ? '' : 's'} à retravailler',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Text(
                          '${wrongIds.length}',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFE87863),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 17),
                  for (final category in availableGroups) ...[
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CategoryGlyph(category: category, size: 45),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  category.title,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                              ),
                              Text(
                                '${grouped[category.id]} erreur${grouped[category.id] == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          for (final question in wrongQuestions.where(
                            (item) => item.categoryId == category.id,
                          ))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 5),
                                    child: Icon(
                                      Icons.circle,
                                      size: 6,
                                      color: Color(0xFFE87863),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      question.prompt,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        height: 1.35,
                                        color: AppTheme.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const SizedBox(height: 6),
                          OutlinedButton.icon(
                            onPressed: () => context.push(
                              '/quiz/${category.id}?review=true',
                            ),
                            icon: const Icon(Icons.replay_rounded),
                            label: const Text('Refaire les questions'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 11),
                  ],
                  const Center(child: DemoPill()),
                ],
              ),
      ),
    );
  }
}
