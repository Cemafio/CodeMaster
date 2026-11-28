import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/learning_models.dart';
import '../../data/repositories/local_database.dart';
import '../../shared/widgets/road_sign_artwork.dart';
import '../../shared/widgets/ui_components.dart';

class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(categoriesProvider);
    ref.invalidate(lessonsProvider);
    ref.invalidate(roadSignsProvider);
    ref.invalidate(databaseSummaryProvider);
    ref.invalidate(adminUsersProvider);
    await Future.wait([
      ref.read(categoriesProvider.future),
      ref.read(lessonsProvider.future),
      ref.read(roadSignsProvider.future),
      ref.read(databaseSummaryProvider.future),
      ref.read(adminUsersProvider.future),
    ]);
  }

  Future<void> _editLesson(
    BuildContext context,
    WidgetRef ref,
    List<LearningCategory> categories,
    List<Lesson> lessons, {
    Lesson? lesson,
    String? categoryId,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _LessonEditor(
        categories: categories,
        lessons: lessons,
        lesson: lesson,
        categoryId: categoryId,
      ),
    );
    if (saved == true) await _refresh(ref);
  }

  Future<void> _deleteLesson(
    BuildContext context,
    WidgetRef ref,
    Lesson lesson,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette leçon ?'),
        content: Text(
          '« ${lesson.title} » et ses questions liées seront supprimées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(localDatabaseProvider).deleteLesson(lesson.id);
    await _refresh(ref);
  }

  Future<void> _editRoadSign(
    BuildContext context,
    WidgetRef ref, {
    RoadSign? sign,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _RoadSignEditor(sign: sign),
    );
    if (saved == true) {
      ref.invalidate(roadSignsProvider);
      await ref.read(roadSignsProvider.future);
    }
  }

  Future<void> _deleteRoadSign(
    BuildContext context,
    WidgetRef ref,
    RoadSign sign,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce panneau ?'),
        content: Text('« ${sign.name} » sera retiré de la bibliothèque.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(localDatabaseProvider).deleteRoadSign(sign.id);
    ref.invalidate(roadSignsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesState = ref.watch(categoriesProvider);
    final lessonsState = ref.watch(lessonsProvider);
    final summaryState = ref.watch(databaseSummaryProvider);
    final usersState = ref.watch(adminUsersProvider);
    final roadSignsState = ref.watch(roadSignsProvider);
    if (categoriesState.isLoading || lessonsState.isLoading) {
      return const Scaffold(
        body: LoadingState(message: 'Chargement de l’espace admin…'),
      );
    }
    if (categoriesState.hasError || lessonsState.hasError) {
      return Scaffold(
        body: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Données indisponibles',
          message: 'Les contenus locaux n’ont pas pu être chargés.',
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
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Espace administrateur'),
          actions: [
            IconButton(
              tooltip: 'Actualiser les données',
              onPressed: () => _refresh(ref),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.menu_book_rounded), text: 'Leçons'),
              Tab(icon: Icon(Icons.traffic_rounded), text: 'Panneaux'),
              Tab(icon: Icon(Icons.people_alt_rounded), text: 'Comptes'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _AdminLessonsTab(
              categories: categories,
              lessons: lessons,
              onAdd: (categoryId) => _editLesson(
                context,
                ref,
                categories,
                lessons,
                categoryId: categoryId,
              ),
              onEdit: (lesson) => _editLesson(
                context,
                ref,
                categories,
                lessons,
                lesson: lesson,
              ),
              onDelete: (lesson) => _deleteLesson(context, ref, lesson),
              onQuestions: (lesson) async {
                await context.push('/admin/lesson/${lesson.id}/questions');
                await _refresh(ref);
              },
              onRefresh: () => _refresh(ref),
            ),
            roadSignsState.when(
              loading: () =>
                  const LoadingState(message: 'Chargement de la bibliothèque…'),
              error: (_, _) => EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Bibliothèque indisponible',
                message: 'Impossible de charger les panneaux.',
                actionLabel: 'Réessayer',
                onAction: () => ref.invalidate(roadSignsProvider),
              ),
              data: (signs) => _AdminRoadSignsTab(
                signs: signs,
                onAdd: () => _editRoadSign(context, ref),
                onEdit: (sign) => _editRoadSign(context, ref, sign: sign),
                onDelete: (sign) => _deleteRoadSign(context, ref, sign),
              ),
            ),
            _AdminAccountsTab(
              summaryState: summaryState,
              usersState: usersState,
              onRefresh: () => _refresh(ref),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminLessonsTab extends StatefulWidget {
  const _AdminLessonsTab({
    required this.categories,
    required this.lessons,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onQuestions,
    required this.onRefresh,
  });

  final List<LearningCategory> categories;
  final List<Lesson> lessons;
  final ValueChanged<String> onAdd;
  final ValueChanged<Lesson> onEdit;
  final ValueChanged<Lesson> onDelete;
  final ValueChanged<Lesson> onQuestions;
  final Future<void> Function() onRefresh;

  @override
  State<_AdminLessonsTab> createState() => _AdminLessonsTabState();
}

class _AdminLessonsTabState extends State<_AdminLessonsTab> {
  late String _selectedCategoryId = widget.categories.first.id;

  @override
  Widget build(BuildContext context) {
    final selectedCategory = widget.categories.firstWhere(
      (category) => category.id == _selectedCategoryId,
      orElse: () => widget.categories.first,
    );
    final categoryLessons = widget.lessons
        .where((lesson) => lesson.categoryId == selectedCategory.id)
        .toList();

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(17, 14, 17, 30),
        children: [
          const Text(
            'Choisis un thème pour afficher et gérer ses leçons.',
            style: TextStyle(color: AppTheme.muted),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 9),
              itemBuilder: (context, index) {
                final category = widget.categories[index];
                final selected = category.id == _selectedCategoryId;
                return InkWell(
                  onTap: () =>
                      setState(() => _selectedCategoryId = category.id),
                  borderRadius: BorderRadius.circular(18),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 108,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFFE5F4EB) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected
                            ? AppTheme.green
                            : const Color(0xFFE3E9E5),
                        width: selected ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CategoryGlyph(category: category, size: 35),
                        const SizedBox(height: 4),
                        Text(
                          category.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: selected
                                ? FontWeight.w900
                                : FontWeight.w700,
                            color: selected ? AppTheme.green : AppTheme.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 9,
            crossAxisSpacing: 9,
            childAspectRatio: 1.75,
            children: [
              _MetricCard(
                label: 'Leçons',
                value: '${widget.lessons.length}',
                icon: Icons.menu_book_rounded,
              ),
              _MetricCard(
                label: 'Questions',
                value:
                    '${widget.lessons.fold<int>(0, (total, lesson) => total + lesson.questionCount)}',
                icon: Icons.quiz_rounded,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedCategory.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '${categoryLessons.length} leçon${categoryLessons.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => widget.onAdd(selectedCategory.id),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Ajouter'),
              ),
            ],
          ),
          const SizedBox(height: 9),
          if (categoryLessons.isEmpty)
            const AppCard(
              child: Text(
                'Aucune leçon dans ce thème. Ajoute-en une pour commencer.',
              ),
            ),
          for (final lesson in categoryLessons) ...[
            _LessonAdminCard(
              lesson: lesson,
              category: selectedCategory,
              onEdit: () => widget.onEdit(lesson),
              onDelete: () => widget.onDelete(lesson),
              onQuestions: () => widget.onQuestions(lesson),
            ),
            const SizedBox(height: 9),
          ],
        ],
      ),
    );
  }
}

class _AdminRoadSignsTab extends StatelessWidget {
  const _AdminRoadSignsTab({
    required this.signs,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<RoadSign> signs;
  final VoidCallback onAdd;
  final ValueChanged<RoadSign> onEdit;
  final ValueChanged<RoadSign> onDelete;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    floatingActionButton: FloatingActionButton.extended(
      onPressed: onAdd,
      icon: const Icon(Icons.add_rounded),
      label: const Text('Ajouter un panneau'),
    ),
    body: signs.isEmpty
        ? const EmptyState(
            icon: Icons.traffic_rounded,
            title: 'Bibliothèque vide',
            message: 'Ajoute les panneaux de ta formation ici.',
          )
        : ListView.separated(
            padding: const EdgeInsets.fromLTRB(17, 14, 17, 95),
            itemCount: signs.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 9),
            itemBuilder: (context, index) {
              if (index == 0) {
                return const Padding(
                  padding: EdgeInsets.only(bottom: 4),
                  child: Text(
                    'Gère les noms, significations, explications et illustrations de la bibliothèque.',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                );
              }
              final sign = signs[index - 1];
              return AppCard(
                child: Row(
                  children: [
                    RoadSignArtwork(
                      kind: sign.kind,
                      size: 52,
                      semanticLabel: sign.name,
                      imageBytes: sign.imageBytes,
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sign.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${sign.category} · ${sign.meaning}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (action) =>
                          action == 'edit' ? onEdit(sign) : onDelete(sign),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Modifier')),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Supprimer'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
  );
}

class _AdminAccountsTab extends StatelessWidget {
  const _AdminAccountsTab({
    required this.summaryState,
    required this.usersState,
    required this.onRefresh,
  });

  final AsyncValue<DatabaseSummary> summaryState;
  final AsyncValue<List<Map<String, Object?>>> usersState;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(17, 14, 17, 30),
      children: [
        const Text(
          'Comptes et activité des utilisateurs, séparés de la gestion des leçons.',
          style: TextStyle(color: AppTheme.muted),
        ),
        const SizedBox(height: 14),
        summaryState.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => const Text('Statistiques indisponibles.'),
          data: (summary) => GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 9,
            crossAxisSpacing: 9,
            childAspectRatio: 1.75,
            children: [
              _MetricCard(
                label: 'Comptes',
                value: '${summary.users}',
                icon: Icons.people_alt_rounded,
              ),
              _MetricCard(
                label: 'Réponses enregistrées',
                value: '${summary.attempts}',
                icon: Icons.fact_check_rounded,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionTitle('Liste des comptes'),
        const SizedBox(height: 9),
        usersState.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) =>
              const AppCard(child: Text('Impossible de charger les comptes.')),
          data: (users) => users.isEmpty
              ? const AppCard(child: Text('Aucun compte enregistré.'))
              : AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var index = 0; index < users.length; index++) ...[
                        _UserSummaryTile(user: users[index]),
                        if (index < users.length - 1)
                          const Divider(height: 1, indent: 16, endIndent: 16),
                      ],
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 15),
        const Text(
          'Les comptes sont locaux à cet appareil et ne sont pas synchronisés.',
          style: TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.4),
        ),
      ],
    ),
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => AppCard(
    color: const Color(0xFFEAF4FF),
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
    child: Row(
      children: [
        Icon(icon, color: const Color(0xFF4B83E6), size: 22),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 19,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppTheme.muted, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _LessonAdminCard extends StatelessWidget {
  const _LessonAdminCard({
    required this.lesson,
    required this.category,
    required this.onEdit,
    required this.onDelete,
    required this.onQuestions,
  });
  final Lesson lesson;
  final LearningCategory category;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onQuestions;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.fromLTRB(14, 12, 8, 10),
    child: Column(
      children: [
        Row(
          children: [
            CategoryGlyph(category: category, size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson.title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${category.title} · ${lesson.difficulty} · ${lesson.questionCount} questions',
                    style: const TextStyle(color: AppTheme.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Modifier la leçon')),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Supprimer la leçon'),
                ),
              ],
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onQuestions,
            icon: const Icon(Icons.quiz_outlined, size: 18),
            label: const Text('Gérer les questions'),
          ),
        ),
      ],
    ),
  );
}

class _UserSummaryTile extends StatelessWidget {
  const _UserSummaryTile({required this.user});
  final Map<String, Object?> user;

  @override
  Widget build(BuildContext context) {
    final attempts = user['attempts'] as int? ?? 0;
    final correct = user['correct'] as int? ?? 0;
    final date = DateTime.tryParse(user['created_at']! as String);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFE5F4EB),
        child: Text((user['name']! as String).substring(0, 1).toUpperCase()),
      ),
      title: Text(
        user['name']! as String,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        '${user['email']}\n$attempts réponses · $correct correctes${date == null ? '' : ' · inscrit le ${date.day}/${date.month}/${date.year}'}',
      ),
      isThreeLine: true,
      trailing: user['role'] == 'admin'
          ? const Chip(
              label: Text(
                'ADMIN',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
              ),
            )
          : const Icon(Icons.person_outline_rounded, color: AppTheme.muted),
    );
  }
}

class _LessonEditor extends StatefulWidget {
  const _LessonEditor({
    required this.categories,
    required this.lessons,
    this.lesson,
    this.categoryId,
  });
  final List<LearningCategory> categories;
  final List<Lesson> lessons;
  final Lesson? lesson;
  final String? categoryId;

  @override
  State<_LessonEditor> createState() => _LessonEditorState();
}

class _LessonEditorState extends State<_LessonEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late String _categoryId;
  late String _difficulty;
  late int _order;

  @override
  void initState() {
    super.initState();
    final lesson = widget.lesson;
    _title = TextEditingController(text: lesson?.title ?? '');
    _description = TextEditingController(text: lesson?.description ?? '');
    _categoryId =
        lesson?.categoryId ?? widget.categoryId ?? widget.categories.first.id;
    _difficulty = lesson?.difficulty ?? 'Facile';
    _order =
        lesson?.order ??
        widget.lessons.where((item) => item.categoryId == _categoryId).length +
            1;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final old = widget.lesson;
    final lesson = Lesson(
      id: old?.id ?? 'lesson_${DateTime.now().microsecondsSinceEpoch}',
      categoryId: _categoryId,
      title: _title.text.trim(),
      description: _description.text.trim(),
      difficulty: _difficulty,
      questionCount: old?.questionCount ?? 0,
      order: _order,
    );
    await ProviderScope.containerOf(
      context,
    ).read(localDatabaseProvider).saveLesson(lesson);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final dialogHeight = MediaQuery.sizeOf(context).height * .9;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: SizedBox(
        width: 620,
        height: dialogHeight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.lesson == null ? 'Nouvelle leçon' : 'Modifier la leçon',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _categoryId,
                        decoration: const InputDecoration(labelText: 'Thème'),
                        items: [
                          for (final category in widget.categories)
                            DropdownMenuItem(
                              value: category.id,
                              child: Text(category.title),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _categoryId = value!),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _title,
                        decoration: const InputDecoration(
                          labelText: 'Titre de la leçon',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Le titre est obligatoire.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _description,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                        ),
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _difficulty,
                        decoration: const InputDecoration(
                          labelText: 'Difficulté',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Facile',
                            child: Text('Facile'),
                          ),
                          DropdownMenuItem(
                            value: 'Intermédiaire',
                            child: Text('Intermédiaire'),
                          ),
                          DropdownMenuItem(
                            value: 'Avancé',
                            child: Text('Avancé'),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => _difficulty = value!),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: '$_order',
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Ordre dans le thème',
                        ),
                        validator: (value) => int.tryParse(value ?? '') == null
                            ? 'Saisis un numéro.'
                            : null,
                        onChanged: (value) =>
                            _order = int.tryParse(value) ?? _order,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _save,
                    child: const Text('Enregistrer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LessonQuestionsScreen extends ConsumerWidget {
  const LessonQuestionsScreen({super.key, required this.lessonId});
  final String lessonId;

  Future<void> _editQuestion(
    BuildContext context,
    WidgetRef ref,
    Lesson lesson, {
    QuizQuestion? question,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _QuestionEditor(lesson: lesson, question: question),
    );
    if (saved == true) {
      ref.invalidate(
        lessonQuestionsProvider((
          categoryId: lesson.categoryId,
          lessonId: lesson.id,
        )),
      );
      ref.invalidate(lessonsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessons = ref.watch(lessonsProvider);
    if (lessons.isLoading) {
      return const Scaffold(
        body: LoadingState(message: 'Chargement de la leçon…'),
      );
    }
    if (lessons.hasError) {
      return Scaffold(
        body: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Leçon indisponible',
          message: 'Le contenu local n’a pas pu être chargé.',
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(lessonsProvider),
        ),
      );
    }
    final matches = lessons.requireValue.where(
      (lesson) => lesson.id == lessonId,
    );
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Leçon introuvable.')),
      );
    }
    final lesson = matches.first;
    final questions = ref.watch(
      lessonQuestionsProvider((
        categoryId: lesson.categoryId,
        lessonId: lesson.id,
      )),
    );
    return Scaffold(
      appBar: AppBar(title: Text('Questions · ${lesson.title}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editQuestion(context, ref, lesson),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajouter une question'),
      ),
      body: questions.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const Center(child: Text('Impossible de charger les questions.')),
        data: (items) => items.isEmpty
            ? const Center(
                child: Text('Aucune question. Ajoute-en une pour cette leçon.'),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 95),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 9),
                itemBuilder: (context, index) {
                  final question = items[index];
                  return AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                question.prompt,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  await _editQuestion(
                                    context,
                                    ref,
                                    lesson,
                                    question: question,
                                  );
                                }
                                if (value == 'delete') {
                                  await ref
                                      .read(localDatabaseProvider)
                                      .deleteQuestion(question.id);
                                  ref.invalidate(
                                    lessonQuestionsProvider((
                                      categoryId: lesson.categoryId,
                                      lessonId: lesson.id,
                                    )),
                                  );
                                  ref.invalidate(lessonsProvider);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Modifier'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Supprimer'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        for (
                          var answerIndex = 0;
                          answerIndex < question.answers.length;
                          answerIndex++
                        )
                          Text(
                            '${answerIndex == question.correctAnswer ? '✓' : '·'} ${question.answers[answerIndex]}',
                            style: TextStyle(
                              color: answerIndex == question.correctAnswer
                                  ? AppTheme.green
                                  : AppTheme.muted,
                              fontWeight: answerIndex == question.correctAnswer
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                        if (question.explanation.isNotEmpty) ...[
                          const SizedBox(height: 7),
                          Text(
                            'Explication : ${question.explanation}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _QuestionEditor extends StatefulWidget {
  const _QuestionEditor({required this.lesson, this.question});
  final Lesson lesson;
  final QuizQuestion? question;

  @override
  State<_QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<_QuestionEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _prompt;
  late final TextEditingController _explanation;
  late final List<TextEditingController> _answers;
  late int _correctAnswer;
  late int _answerCount;
  late QuizQuestionType _type;
  RoadSignKind? _signKind;

  @override
  void initState() {
    super.initState();
    final question = widget.question;
    _prompt = TextEditingController(text: question?.prompt ?? '');
    _explanation = TextEditingController(text: question?.explanation ?? '');
    _answerCount = question?.answers.length ?? 4;
    _answers = List.generate(
      4,
      (index) => TextEditingController(
        text: question != null && index < question.answers.length
            ? question.answers[index]
            : '',
      ),
    );
    _correctAnswer = question?.correctAnswer ?? 0;
    _type = question?.type ?? QuizQuestionType.multipleChoice;
    _signKind = question?.signKind;
  }

  @override
  void dispose() {
    _prompt.dispose();
    _explanation.dispose();
    for (final answer in _answers) {
      answer.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final answers = _answers
        .take(_answerCount)
        .map((item) => item.text.trim())
        .toList();
    final question = QuizQuestion(
      id:
          widget.question?.id ??
          'question_${DateTime.now().microsecondsSinceEpoch}',
      categoryId: widget.lesson.categoryId,
      prompt: _prompt.text.trim(),
      answers: answers,
      correctAnswer: _correctAnswer,
      explanation: _explanation.text.trim(),
      difficulty: widget.question?.difficulty ?? 1,
      type: _type,
      signKind: _type == QuizQuestionType.signIdentification ? _signKind : null,
    );
    final container = ProviderScope.containerOf(context);
    await container
        .read(localDatabaseProvider)
        .saveQuestion(question, lessonId: widget.lesson.id);
    if (mounted) Navigator.pop(context, true);
  }

  String _typeLabel(QuizQuestionType type) => switch (type) {
    QuizQuestionType.multipleChoice => 'Choix multiple',
    QuizQuestionType.trueFalse => 'Vrai ou faux',
    QuizQuestionType.signIdentification => 'Identifier un panneau',
    QuizQuestionType.situation => 'Mise en situation',
  };

  @override
  Widget build(BuildContext context) {
    final dialogHeight = MediaQuery.sizeOf(context).height * .92;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: SizedBox(
        width: 660,
        height: dialogHeight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.question == null
                    ? 'Nouvelle question'
                    : 'Modifier la question',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    children: [
                      TextFormField(
                        controller: _prompt,
                        decoration: const InputDecoration(
                          labelText: 'Question',
                        ),
                        minLines: 2,
                        maxLines: 4,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Écris la question.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<QuizQuestionType>(
                        initialValue: _type,
                        decoration: const InputDecoration(
                          labelText: 'Type de question',
                        ),
                        items: [
                          for (final type in QuizQuestionType.values)
                            DropdownMenuItem(
                              value: type,
                              child: Text(_typeLabel(type)),
                            ),
                        ],
                        onChanged: (value) => setState(() => _type = value!),
                      ),
                      if (_type == QuizQuestionType.signIdentification) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<RoadSignKind>(
                          initialValue: _signKind,
                          decoration: const InputDecoration(
                            labelText: 'Illustration du panneau',
                          ),
                          items: [
                            for (final kind in RoadSignKind.values)
                              DropdownMenuItem(
                                value: kind,
                                child: Text(kind.name),
                              ),
                          ],
                          validator: (value) => value == null
                              ? 'Choisis une illustration.'
                              : null,
                          onChanged: (value) =>
                              setState(() => _signKind = value),
                        ),
                      ],
                      const SizedBox(height: 14),
                      for (var index = 0; index < _answerCount; index++) ...[
                        TextFormField(
                          controller: _answers[index],
                          decoration: InputDecoration(
                            labelText: 'Réponse ${index + 1}',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Complète cette réponse.'
                              : null,
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (_answerCount < 4)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => setState(() => _answerCount++),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Ajouter une réponse'),
                          ),
                        ),
                      DropdownButtonFormField<int>(
                        initialValue: _correctAnswer,
                        decoration: const InputDecoration(
                          labelText: 'Bonne réponse',
                        ),
                        items: [
                          for (var index = 0; index < _answerCount; index++)
                            DropdownMenuItem(
                              value: index,
                              child: Text('Réponse ${index + 1}'),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _correctAnswer = value!),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _explanation,
                        decoration: const InputDecoration(
                          labelText: 'Explication après réponse',
                        ),
                        minLines: 2,
                        maxLines: 4,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _save,
                    child: const Text('Enregistrer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoadSignEditor extends StatefulWidget {
  const _RoadSignEditor({this.sign});

  final RoadSign? sign;

  @override
  State<_RoadSignEditor> createState() => _RoadSignEditorState();
}

class _RoadSignEditorState extends State<_RoadSignEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _meaning;
  late final TextEditingController _explanation;
  late String _category;
  late RoadSignKind _kind;
  late Uint8List? _imageBytes;

  static const _categories = [
    'Danger',
    'Interdiction',
    'Obligation',
    'Indication',
    'Priorité',
  ];

  @override
  void initState() {
    super.initState();
    final sign = widget.sign;
    _name = TextEditingController(text: sign?.name ?? '');
    _meaning = TextEditingController(text: sign?.meaning ?? '');
    _explanation = TextEditingController(text: sign?.explanation ?? '');
    _category = sign?.category ?? _categories.first;
    _kind = sign?.kind ?? RoadSignKind.stop;
    _imageBytes = sign?.imageBytes;
  }

  @override
  void dispose() {
    _name.dispose();
    _meaning.dispose();
    _explanation.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final colorValue = switch (_category) {
      'Danger' => 0xFFEA5A55,
      'Interdiction' => 0xFFD94848,
      'Obligation' => 0xFF4388DB,
      'Indication' => 0xFF4388DB,
      _ => 0xFFEA5A55,
    };
    final sign = RoadSign(
      id: widget.sign?.id ?? '',
      name: _name.text.trim(),
      meaning: _meaning.text.trim(),
      explanation: _explanation.text.trim(),
      category: _category,
      kind: _kind,
      colorValue: colorValue,
      imageBytes: _imageBytes,
    );
    await ProviderScope.containerOf(
      context,
    ).read(localDatabaseProvider).saveRoadSign(sign);
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() => _imageBytes = bytes);
    } catch (error) {
      debugPrint('Échec de la sélection du panneau : $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de charger cette image : $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dialogHeight = MediaQuery.sizeOf(context).height * .88;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: SizedBox(
        width: 620,
        height: dialogHeight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(23, 21, 23, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.sign == null ? 'Nouveau panneau' : 'Modifier le panneau',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 15),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    children: [
                      Center(
                        child: Container(
                          width: 170,
                          height: 150,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F6F4),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: RoadSignArtwork(
                            kind: _kind,
                            size: 126,
                            semanticLabel: _name.text,
                            imageBytes: _imageBytes,
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _pickImage,
                            icon: const Icon(Icons.image_outlined),
                            label: Text(
                              _imageBytes == null
                                  ? 'Importer une image'
                                  : 'Changer l’image',
                            ),
                          ),
                          if (_imageBytes != null)
                            TextButton.icon(
                              onPressed: () =>
                                  setState(() => _imageBytes = null),
                              icon: const Icon(Icons.delete_outline_rounded),
                              label: const Text('Retirer'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'Nom du panneau',
                        ),
                        validator: _requiredField,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        decoration: const InputDecoration(
                          labelText: 'Catégorie',
                        ),
                        items: [
                          for (final category in _categories)
                            DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _category = value!),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<RoadSignKind>(
                        initialValue: _kind,
                        decoration: const InputDecoration(
                          labelText: 'Illustration',
                        ),
                        items: [
                          for (final kind in RoadSignKind.values)
                            DropdownMenuItem(
                              value: kind,
                              child: Text(_kindLabel(kind)),
                            ),
                        ],
                        onChanged: (value) => setState(() => _kind = value!),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _meaning,
                        decoration: const InputDecoration(
                          labelText: 'Signification',
                        ),
                        minLines: 2,
                        maxLines: 4,
                        validator: _requiredField,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _explanation,
                        decoration: const InputDecoration(
                          labelText: 'Explication détaillée',
                        ),
                        minLines: 3,
                        maxLines: 6,
                        validator: _requiredField,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _save,
                    child: const Text('Enregistrer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _requiredField(String? value) => value == null || value.trim().isEmpty
      ? 'Ce champ est obligatoire.'
      : null;

  String _kindLabel(RoadSignKind kind) => switch (kind) {
    RoadSignKind.dangerCurve => 'Virage dangereux',
    RoadSignKind.slipperyRoad => 'Chaussée glissante',
    RoadSignKind.noEntry => 'Sens interdit',
    RoadSignKind.speedLimit => 'Limitation de vitesse',
    RoadSignKind.straightAhead => 'Tout droit obligatoire',
    RoadSignKind.cycleTrack => 'Piste cyclable',
    RoadSignKind.parking => 'Stationnement',
    RoadSignKind.pedestrianCrossing => 'Passage piéton',
    RoadSignKind.stop => 'STOP',
    RoadSignKind.yield => 'Cédez-le-passage',
  };
}
