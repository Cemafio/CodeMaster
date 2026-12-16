import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/learning_models.dart';
import '../../shared/widgets/road_sign_artwork.dart';
import '../../shared/widgets/ui_components.dart';
import 'sign_quiz_generator.dart';

enum _Phase { setup, quiz, result }

/// Quiz 100 % généré depuis la bibliothèque de panneaux.
/// Indépendant des leçons et des quiz classiques.
class SignQuizScreen extends ConsumerStatefulWidget {
  const SignQuizScreen({super.key});

  @override
  ConsumerState<SignQuizScreen> createState() => _SignQuizScreenState();
}

class _SignQuizScreenState extends ConsumerState<SignQuizScreen> {
  _Phase _phase = _Phase.setup;
  int _count = 10;
  bool _photosOnly = false;

  List<SignQuizQuestion> _questions = const [];
  final List<SignQuizQuestion> _missed = [];
  int _index = 0;
  int? _selected;
  int _correct = 0;

  void _start(List<RoadSign> all, {List<RoadSign>? subjects}) {
    final questions = generateSignQuiz(
      all: all,
      subjects: subjects,
      count: _count,
    );
    if (questions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Impossible de générer des questions. Complète les panneaux.',
          ),
        ),
      );
      return;
    }
    setState(() {
      _questions = questions;
      _missed.clear();
      _index = 0;
      _selected = null;
      _correct = 0;
      _phase = _Phase.quiz;
    });
  }

  void _answer(int index) {
    if (_selected != null) return;
    final question = _questions[_index];
    final ok = index == question.correctIndex;
    setState(() {
      _selected = index;
      if (ok) {
        _correct++;
      } else {
        _missed.add(question);
      }
    });
  }

  void _next() {
    if (_index >= _questions.length - 1) {
      setState(() => _phase = _Phase.result);
    } else {
      setState(() {
        _index++;
        _selected = null;
      });
    }
  }

  Future<void> _close() async {
    if (_phase != _Phase.quiz) {
      Navigator.of(context).pop();
      return;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Quitter le quiz ?'),
        content: const Text('Ta progression dans ce quiz sera perdue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Continuer'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Quitter'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final signsState = ref.watch(roadSignsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz des panneaux'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: _close,
        ),
      ),
      body: signsState.when(
        loading: () => const LoadingState(message: 'Chargement des panneaux…'),
        error: (_, _) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Bibliothèque indisponible',
          message: 'Les panneaux n’ont pas pu être chargés.',
          actionLabel: 'Réessayer',
          onAction: () => ref.invalidate(roadSignsProvider),
        ),
        data: (signs) {
          if (signs.length < 2) {
            return const EmptyState(
              icon: Icons.traffic_rounded,
              title: 'Pas assez de panneaux',
              message:
                  'Ajoute au moins 2 panneaux dans la bibliothèque (espace administrateur) pour générer un quiz.',
            );
          }
          return PagePadding(
            child: switch (_phase) {
              _Phase.setup => _setup(context, signs),
              _Phase.quiz => _quiz(context),
              _Phase.result => _result(context, signs),
            },
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------ Préparation
  Widget _setup(BuildContext context, List<RoadSign> signs) {
    final withPhoto = signs.where((s) => s.imageBytes != null).toList();
    final usePhotos = _photosOnly && withPhoto.isNotEmpty;
    final subjects = usePhotos ? withPhoto : signs;
    final total = min(_count, subjects.length);
    return ListView(
      children: [
        const SizedBox(height: 8),
        AppCard(
          color: const Color(0xFFEAF4FF),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: Color(0xFF4B83E6)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Les questions sont générées automatiquement depuis ta bibliothèque : '
                  '${signs.length} panneaux, dont ${withPhoto.length} avec photo.',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Color(0xFF355577),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Nombre de questions',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final value in const [5, 10, 20])
              ChoiceChip(
                label: Text('$value'),
                selected: _count == value,
                onSelected: (_) => setState(() => _count = value),
              ),
          ],
        ),
        const SizedBox(height: 14),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: usePhotos,
          onChanged: withPhoto.isEmpty
              ? null
              : (value) => setState(() => _photosOnly = value),
          title: const Text('Seulement les panneaux avec photo'),
          subtitle: Text(
            withPhoto.isEmpty
                ? 'Aucun panneau n’a encore de photo.'
                : '${withPhoto.length} disponible${withPhoto.length > 1 ? 's' : ''}',
          ),
        ),
        const SizedBox(height: 22),
        ElevatedButton(
          onPressed: subjects.isEmpty
              ? null
              : () => _start(signs, subjects: usePhotos ? subjects : null),
          child: Text('Commencer · $total question${total > 1 ? 's' : ''}'),
        ),
      ],
    );
  }

  // ------------------------------------------------------------------- Quiz
  Widget _quiz(BuildContext context) {
    final question = _questions[_index];
    final sign = question.sign;
    final answered = _selected != null;
    final wasCorrect = _selected == question.correctIndex;
    final last = _index == _questions.length - 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: MiniProgress(
                value: (_index + (answered ? 1 : 0)) / _questions.length,
                height: 9,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${_index + 1}/${_questions.length}',
              style: const TextStyle(
                color: AppTheme.muted,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Expanded(
          child: ListView(
            children: [
              Text(
                'QUESTION ${_index + 1}',
                style: const TextStyle(
                  color: AppTheme.green,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              Center(child: SignPhotoCard(sign: sign)),
              const SizedBox(height: 16),
              Text(
                question.prompt,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < question.answers.length; i++) ...[
                _SignAnswerTile(
                  label: question.answers[i],
                  index: i,
                  selected: _selected == i,
                  locked: answered,
                  correct: i == question.correctIndex,
                  onTap: () => _answer(i),
                ),
                const SizedBox(height: 9),
              ],
              if (answered) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: wasCorrect
                        ? const Color(0xFFE7F5EC)
                        : const Color(0xFFFFECE9),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        wasCorrect
                            ? Icons.check_circle_rounded
                            : Icons.info_rounded,
                        color: wasCorrect
                            ? AppTheme.green
                            : const Color(0xFFD45B4E),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              wasCorrect ? 'Bien joué !' : 'À retenir',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              sign.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (sign.meaning.trim().isNotEmpty)
                              Text(
                                sign.meaning,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            if (sign.explanation.trim().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                sign.explanation,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        ElevatedButton(
          onPressed: answered ? _next : null,
          child: Text(
            !answered
                ? 'Sélectionnez une réponse'
                : (last ? 'Voir le résultat' : 'Question suivante'),
          ),
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  // --------------------------------------------------------------- Résultat
  Widget _result(BuildContext context, List<RoadSign> signs) {
    final total = _questions.length;
    final ratio = total == 0 ? 0.0 : _correct / total;
    final passed = ratio >= .6;
    return ListView(
      children: [
        const SizedBox(height: 16),
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => SizedBox(
              width: 150,
              height: 150,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 150,
                    height: 150,
                    child: CircularProgressIndicator(
                      value: value,
                      strokeWidth: 11,
                      strokeCap: StrokeCap.round,
                      backgroundColor: const Color(0xFFE7ECE8),
                      color: passed ? AppTheme.green : const Color(0xFFF2A53B),
                    ),
                  ),
                  Text(
                    '${(value * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          passed ? 'Tu connais tes panneaux !' : 'Encore un peu de pratique',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 6),
        Text(
          '$_correct bonne${_correct > 1 ? 's' : ''} réponse${_correct > 1 ? 's' : ''} sur $total',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        if (_missed.isNotEmpty) ...[
          const SizedBox(height: 22),
          Text('À revoir', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final question in _missed) ...[
            AppCard(
              child: Row(
                children: [
                  _MiniSign(sign: question.sign, size: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          question.sign.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          question.sign.meaning,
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
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        const SizedBox(height: 18),
        if (_missed.isNotEmpty) ...[
          ElevatedButton(
            onPressed: () =>
                _start(signs, subjects: [for (final q in _missed) q.sign]),
            child: const Text('Refaire les erreurs'),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton(
          onPressed: () => setState(() => _phase = _Phase.setup),
          child: const Text('Nouveau quiz'),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Terminer'),
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

// ===================================================================== Widgets

/// Photo du panneau (ou illustration simple s'il n'a pas de photo).
/// Toucher la photo l'ouvre en grand.
class SignPhotoCard extends StatelessWidget {
  const SignPhotoCard({super.key, required this.sign, this.size = 160});
  final RoadSign sign;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bytes = sign.imageBytes;
    return Semantics(
      image: true,
      label: 'Panneau à identifier',
      child: GestureDetector(
        onTap: bytes == null ? null : () => _zoom(context, bytes),
        child: Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F4F1),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _SignImage(sign: sign, size: size - 20),
              if (bytes != null)
                const Positioned(
                  right: 0,
                  bottom: 0,
                  child: Icon(
                    Icons.zoom_in_rounded,
                    size: 20,
                    color: AppTheme.muted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _zoom(BuildContext context, Uint8List bytes) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(child: Image.memory(bytes, fit: BoxFit.contain)),
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(dialogContext),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignImage extends StatelessWidget {
  const _SignImage({required this.sign, required this.size});
  final RoadSign sign;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bytes = sign.imageBytes;
    final fallback = Center(
      child: RoadSignArtwork(kind: sign.kind, size: size * .8),
    );
    if (bytes == null) return fallback;
    return Image.memory(
      bytes,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class _MiniSign extends StatelessWidget {
  const _MiniSign({required this.sign, required this.size});
  final RoadSign sign;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      color: const Color(0xFFF0F4F1),
      borderRadius: BorderRadius.circular(14),
    ),
    child: _SignImage(sign: sign, size: size - 10),
  );
}

class _SignAnswerTile extends StatelessWidget {
  const _SignAnswerTile({
    required this.label,
    required this.index,
    required this.selected,
    required this.locked,
    required this.correct,
    required this.onTap,
  });
  final String label;
  final int index;
  final bool selected;
  final bool locked;
  final bool correct;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showCorrect = locked && correct;
    final showWrong = locked && selected && !correct;
    final result = showCorrect || showWrong;
    final color = showCorrect ? AppTheme.green : const Color(0xFFD45B4E);
    return InkWell(
      onTap: locked ? null : onTap,
      borderRadius: BorderRadius.circular(17),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: result ? color.withValues(alpha: .09) : Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: result ? color : const Color(0xFFE3E9E5),
            width: result ? 1.7 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: result ? color : const Color(0xFFF1F4F2),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: result
                    ? Icon(
                        showCorrect ? Icons.check_rounded : Icons.close_rounded,
                        color: Colors.white,
                        size: 17,
                      )
                    : Text(
                        String.fromCharCode(65 + index),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.muted,
                          fontSize: 12,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: AppTheme.ink,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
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

/// Carte d'entrée à placer dans la page "Votre parcours".
class SignQuizEntryCard extends ConsumerWidget {
  const SignQuizEntryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signs =
        ref.watch(roadSignsProvider).valueOrNull ?? const <RoadSign>[];
    final photos = signs.where((s) => s.imageBytes != null).length;
    final ready = signs.length >= 2;
    return Material(
      color: const Color(0xFFE5F4EB),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(
          context,
          rootNavigator: true,
        ).push(MaterialPageRoute<void>(builder: (_) => const SignQuizScreen())),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppTheme.green.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.traffic_rounded, color: AppTheme.green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quiz des panneaux',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ready
                          ? 'Généré depuis ta bibliothèque · ${signs.length} panneaux, $photos avec photo'
                          : 'Ajoute des panneaux dans la bibliothèque pour le débloquer',
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: AppTheme.green),
            ],
          ),
        ),
      ),
    );
  }
}
