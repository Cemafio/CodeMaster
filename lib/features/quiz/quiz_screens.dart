import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_providers.dart';
import '../../core/state/progress_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/mock/demo_content.dart';
import '../../data/models/learning_models.dart';
import '../../shared/widgets/ui_components.dart';
import '../../shared/widgets/road_sign_artwork.dart';

class QuizSummary {
  const QuizSummary({
    required this.categoryId,
    required this.correct,
    required this.total,
    required this.reviewOnly,
    this.lessonId,
  });
  final String categoryId;
  final int correct;
  final int total;
  final bool reviewOnly;
  final String? lessonId;
  int get mistakes => total - correct;
  int get xp =>
      correct * 10 +
      (correct / (total == 0 ? 1 : total) >= .6 && !reviewOnly ? 20 : 0);
  double get ratio => total == 0 ? 0 : correct / total;
}

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({
    super.key,
    required this.categoryId,
    this.reviewOnly = false,
    this.lessonId,
  });
  final String categoryId;
  final bool reviewOnly;
  final String? lessonId;

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  int _index = 0;
  int? _selected; // choix unique
  final Set<int> _picked = {}; // cases cochées (sélection multiple)
  bool _answered = false; // la question est corrigée
  bool _lastCorrect = false; // résultat de la dernière correction
  int _correct = 0;
  List<QuizQuestion>? _reviewItems;
  final _stopwatch = Stopwatch()..start();

  List<QuizQuestion> _items(List<String> wrongIds, List<QuizQuestion> bank) {
    if (!widget.reviewOnly) return bank;
    // Freeze the review queue for this quiz. Answering correctly updates
    // progressProvider immediately; rebuilding the queue from wrongIds here
    // would remove the current item before the user advances.
    return _reviewItems ??= bank
        .where((question) => wrongIds.contains(question.id))
        .toList();
  }

  void _answer(int index, QuizQuestion question) {
    if (_answered) return;
    _submit(question, index == question.correctAnswer, selected: index);
  }

  void _toggle(int index) {
    if (_answered) return;
    setState(() {
      if (!_picked.remove(index)) _picked.add(index);
    });
  }

  void _validateMulti(QuizQuestion question) {
    if (_answered || _picked.isEmpty) return;
    _submit(question, question.isCorrectSelection(_picked));
  }

  void _submit(QuizQuestion question, bool isCorrect, {int? selected}) {
    setState(() {
      _answered = true;
      _lastCorrect = isCorrect;
      _selected = selected;
      if (isCorrect) _correct++;
    });
    ref.read(progressProvider.notifier).recordAnswer(question.id, isCorrect);
    final user = ref.read(authSessionProvider).currentUser;
    if (user != null) {
      unawaited(
        ref
            .read(localDatabaseProvider)
            .recordAttempt(user.id, question.id, isCorrect),
      );
    }
  }

  void _finish(List<QuizQuestion> items) {
    final passed = _correct / items.length >= .6;
    _stopwatch.stop();
    ref
        .read(progressProvider.notifier)
        .finishQuiz(
          widget.categoryId,
          _stopwatch.elapsed.inSeconds,
          passed: passed && !widget.reviewOnly,
        );
    context.pushReplacement(
      '/result',
      extra: QuizSummary(
        categoryId: widget.categoryId,
        correct: _correct,
        total: items.length,
        reviewOnly: widget.reviewOnly,
        lessonId: widget.lessonId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roadSignsState = ref.watch(roadSignsProvider);
    final roadSigns = roadSignsState.valueOrNull ?? <RoadSign>[];
    final questionState = ref.watch(
      lessonQuestionsProvider((
        categoryId: widget.categoryId,
        lessonId: widget.lessonId,
      )),
    );

    if (questionState.isLoading) {
      return const Scaffold(
        body: LoadingState(message: 'Chargement des questions…'),
      );
    }
    if (questionState.hasError) {
      return Scaffold(
        body: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Quiz indisponible',
          message: 'Les questions locales n’ont pas pu être chargées.',
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(
            lessonQuestionsProvider((
              categoryId: widget.categoryId,
              lessonId: widget.lessonId,
            )),
          ),
        ),
      );
    }
    final wrongIds = ref.watch(progressProvider).wrongIds;
    final items = _items(wrongIds, questionState.requireValue);
    if (items.isEmpty) {
      final isAdmin =
          ref.watch(authSessionProvider).currentUser?.isAdmin ?? false;
      final destination = widget.reviewOnly
          ? '/review'
          : (isAdmin ? '/admin' : '/learn');
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: widget.reviewOnly
              ? Icons.check_rounded
              : Icons.menu_book_rounded,
          title: widget.reviewOnly ? 'Aucune erreur à revoir' : 'Leçon vide',
          message: widget.reviewOnly
              ? 'Les questions ratées apparaîtront ici après les quiz.'
              : (isAdmin
                    ? 'Ajoute des questions à cette leçon dans l’espace administrateur.'
                    : 'Cette leçon ne contient pas encore de questions.'),
          actionLabel: widget.reviewOnly
              ? 'Retour aux révisions'
              : (isAdmin ? 'Ajouter des questions' : 'Retour au parcours'),
          actionIcon: widget.reviewOnly
              ? Icons.replay_rounded
              : Icons.route_rounded,
          onAction: () => context.go(destination),
        ),
      );
    }
    final question = items[_index.clamp(0, items.length - 1)];
    final isMulti = question.isMultiSelect;
    final progress = ref.watch(progressProvider);
    final category = categories.firstWhere(
      (item) => item.id == widget.categoryId,
      orElse: () => categories.first,
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => _confirmExit(context),
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text(
          widget.reviewOnly ? 'Révision des erreurs' : category.title,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Row(
              children: [
                const Icon(
                  Icons.favorite_rounded,
                  color: Color(0xFFE76573),
                  size: 18,
                ),
                const SizedBox(width: 5),
                Text(
                  '${progress.hearts}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
      body: PagePadding(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: MiniProgress(
                    value: (_index + (_answered ? 1 : 0)) / items.length,
                    height: 9,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${_index + 1}/${items.length}',
                  style: const TextStyle(
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),
            Text(
              'QUESTION ${_index + 1}',
              style: const TextStyle(
                color: AppTheme.green,
                fontWeight: FontWeight.w900,
                fontSize: 11,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              switch (question.type) {
                QuizQuestionType.trueFalse => 'VRAI OU FAUX',
                QuizQuestionType.signIdentification => 'IDENTIFIER UN PANNEAU',
                QuizQuestionType.situation => 'MISE EN SITUATION',
                QuizQuestionType.multipleSelect => 'SELECTION MULTIPLE',
              },
              style: const TextStyle(
                color: AppTheme.muted,
                fontWeight: FontWeight.w800,
                fontSize: 9,
                letterSpacing: .8,
              ),
            ),
            const SizedBox(height: 10),
            if (question.signKind != null)
              Builder(
                builder: (context) {
                  final matchingSigns = roadSigns
                      .where((sign) => sign.kind == question.signKind)
                      .toList();

                  final roadSign = matchingSigns.isNotEmpty
                      ? matchingSigns.first
                      : null;

                  return Center(
                    child: Container(
                      width: 140,
                      height: 140,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F4F1),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: roadSign?.imageBytes != null
                          ? Image.memory(
                              roadSign!.imageBytes!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) {
                                return RoadSignArtwork(
                                  kind: question.signKind!,
                                  size: 100,
                                );
                              },
                            )
                          : RoadSignArtwork(
                              kind: question.signKind!,
                              size: 100,
                            ),
                    ),
                  );
                },
              ),

            if (question.signKind != null) const SizedBox(height: 14),
            Text(
              question.prompt,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 18),
            Text(
              isMulti
                  ? 'Cochez toutes les bonnes réponses (${question.correctSet.length})'
                  : 'Choisissez la meilleure réponse',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: question.answers.length,
                separatorBuilder: (_, _) => const SizedBox(height: 9),
                itemBuilder: (context, index) => _AnswerTile(
                  label: question.answers[index],
                  index: index,
                  multi: isMulti,
                  selected: isMulti
                      ? _picked.contains(index)
                      : _selected == index,
                  locked: _answered,
                  correct: question.correctSet.contains(index),
                  onTap: () =>
                      isMulti ? _toggle(index) : _answer(index, question),
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: !_answered
                  ? const SizedBox.shrink()
                  : Container(
                      key: ValueKey(_answered),
                      margin: const EdgeInsets.only(bottom: 13),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _lastCorrect
                            ? const Color(0xFFE7F5EC)
                            : const Color(0xFFFFECE9),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            _lastCorrect
                                ? Icons.check_circle_rounded
                                : Icons.info_rounded,
                            color: _lastCorrect
                                ? AppTheme.green
                                : const Color(0xFFD45B4E),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _lastCorrect ? 'Bien joué !' : 'À retenir',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                if (question.explanation.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    question.explanation,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            ElevatedButton(
              onPressed: (!_answered && !(isMulti && _picked.isNotEmpty))
                  ? null
                  : () {
                      if (!_answered) {
                        _validateMulti(question);
                        return;
                      }
                      if (_index == items.length - 1) {
                        _finish(items);
                      } else {
                        setState(() {
                          _index++;
                          _selected = null;
                          _picked.clear();
                          _answered = false;
                          _lastCorrect = false;
                        });
                      }
                    },
              child: Text(
                !_answered
                    ? (isMulti
                          ? (_picked.isEmpty
                                ? 'Cochez vos réponses'
                                : 'Valider')
                          : 'Sélectionnez une réponse')
                    : (_index == items.length - 1
                          ? 'Voir le résultat'
                          : 'Question suivante'),
              ),
            ),
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmExit(BuildContext context) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quitter la leçon ?'),
        content: const Text(
          'Votre progression dans ce quiz ne sera pas comptée comme une leçon terminée.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continuer'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Quitter'),
          ),
        ],
      ),
    );
    if (leave == true && context.mounted) context.pop();
  }
}

class _AnswerTile extends StatelessWidget {
  const _AnswerTile({
    required this.label,
    required this.index,
    required this.selected,
    required this.locked,
    required this.correct,
    required this.onTap,
    this.multi = false,
  });
  final String label;
  final int index;
  final bool selected;
  final bool locked;
  final bool correct;
  final bool multi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showCorrect = locked && correct;
    final showWrong = locked && selected && !correct;
    final picked = !locked && selected; // coché, pas encore corrigé
    final result = showCorrect || showWrong;
    final color = showCorrect
        ? AppTheme.green
        : (showWrong ? const Color(0xFFD45B4E) : const Color(0xFFE0E7E2));

    Widget badge;
    if (result) {
      badge = Icon(
        showCorrect ? Icons.check_rounded : Icons.close_rounded,
        color: Colors.white,
        size: 17,
      );
    } else if (multi) {
      badge = Icon(
        picked ? Icons.check_rounded : null,
        color: Colors.white,
        size: 17,
      );
    } else {
      badge = Text(
        String.fromCharCode(65 + index),
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: AppTheme.muted,
          fontSize: 12,
        ),
      );
    }

    return InkWell(
      onTap: locked ? null : onTap,
      borderRadius: BorderRadius.circular(17),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: result
              ? color.withValues(alpha: .09)
              : (picked ? AppTheme.green.withValues(alpha: .06) : Colors.white),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: result
                ? color
                : (picked ? AppTheme.green : const Color(0xFFE3E9E5)),
            width: (result || picked) ? 1.7 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: result
                    ? color
                    : (picked ? AppTheme.green : const Color(0xFFF1F4F2)),
                // Carré pour la sélection multiple, rond pour le choix unique.
                shape: multi ? BoxShape.rectangle : BoxShape.circle,
                borderRadius: multi ? BorderRadius.circular(8) : null,
              ),
              child: Center(child: badge),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: AppTheme.ink,
                  fontWeight: (selected || picked)
                      ? FontWeight.w800
                      : FontWeight.w600,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class QuizResultScreen extends StatelessWidget {
  const QuizResultScreen({super.key, required this.summary});
  final QuizSummary summary;

  @override
  Widget build(BuildContext context) {
    final category = categories.firstWhere(
      (item) => item.id == summary.categoryId,
      orElse: () => categories.first,
    );
    final passed = summary.ratio >= .6;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Votre résultat'),
        automaticallyImplyLeading: false,
      ),
      body: PagePadding(
        child: Column(
          children: [
            const Spacer(),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: summary.ratio),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => SizedBox(
                width: 170,
                height: 170,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 170,
                      height: 170,
                      child: CircularProgressIndicator(
                        value: value,
                        strokeWidth: 12,
                        strokeCap: StrokeCap.round,
                        backgroundColor: const Color(0xFFE7ECE8),
                        color: passed
                            ? AppTheme.green
                            : const Color(0xFFF2A53B),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(value * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.navy,
                          ),
                        ),
                        const Text(
                          'de réussite',
                          style: TextStyle(color: AppTheme.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              passed ? 'Belle progression ! 🎉' : 'Chaque essai vous apprend',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 7),
            Text(
              summary.reviewOnly
                  ? 'Révision · ${category.title}'
                  : category.title,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 23),
            Row(
              children: [
                Expanded(
                  child: _ResultStat(
                    label: 'Bonnes réponses',
                    value: '${summary.correct}',
                    color: AppTheme.green,
                    icon: Icons.check_circle_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ResultStat(
                    label: 'À revoir',
                    value: '${summary.mistakes}',
                    color: const Color(0xFFE87863),
                    icon: Icons.error_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _ResultStat(
              label: 'XP gagnés',
              value: '+${summary.xp}',
              color: const Color(0xFFE7A029),
              icon: Icons.bolt_rounded,
              horizontal: true,
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: () {
                final queryParameters = <String, String>{
                  if (summary.lessonId != null) 'lessonId': summary.lessonId!,
                  if (summary.reviewOnly) 'review': 'true',
                };
                final target = Uri(
                  path: '/quiz/${category.id}',
                  queryParameters: queryParameters.isEmpty
                      ? null
                      : queryParameters,
                );
                context.pushReplacement(target.toString());
              },
              child: const Text('Recommencer'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () =>
                  context.go(summary.reviewOnly ? '/review' : '/learn'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: AppTheme.green,
                side: const BorderSide(color: Color(0xFFB7D7C2)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17),
                ),
              ),
              child: const Text('Continuer'),
            ),
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    this.horizontal = false,
  });
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final bool horizontal;

  @override
  Widget build(BuildContext context) => AppCard(
    color: color.withValues(alpha: .08),
    padding: const EdgeInsets.all(14),
    child: horizontal
        ? Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ],
          )
        : Column(
            children: [
              Icon(icon, color: color, size: 21),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
  );
}
