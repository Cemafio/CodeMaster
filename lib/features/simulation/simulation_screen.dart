
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/progress_controller.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/learning_models.dart';
import '../../shared/widgets/road_sign_artwork.dart';
import '../../shared/widgets/ui_components.dart';

class SimulationScreen extends ConsumerStatefulWidget {
  const SimulationScreen({super.key});

  @override
  ConsumerState<SimulationScreen> createState() =>
      _SimulationScreenState();
}

class _SimulationScreenState extends ConsumerState<SimulationScreen> {
  static const _questionCount = 10;
  static const _secondsPerQuestion = 15;

  List<QuizQuestion> _questions = [];
  List<RoadSign> _roadSigns = [];

  Map<String, String> _categoryTitles = {};

  bool _ready = false;
  bool _loadError = false;

  Timer? _timer;

  int _index = 0;
  int _secondsLeft = _secondsPerQuestion;
  int _correct = 0;

  int? _selected;

  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _prepareQuestions();
  }

  // ============================================================
  // CHARGEMENT DES QUESTIONS, CATÉGORIES ET PANNEAUX
  // ============================================================

  Future<void> _prepareQuestions() async {
    try {
      final database = ref.read(localDatabaseProvider);

      final pool = await database.loadQuestions();
      final categories = await database.loadCategories();

      // Chargement de la bibliothèque des panneaux personnalisés.
      final signs = await database.loadRoadSigns();

      if (!mounted) return;

      pool.shuffle(Random());

      setState(() {
        _questions = pool.take(_questionCount).toList();

        _roadSigns = signs;

        _categoryTitles = {
          for (final category in categories)
            category.id: category.title,
        };

        _ready = true;
        _loadError = false;
      });

      if (_questions.isNotEmpty) {
        _startTimer();
      }
    } catch (error, stackTrace) {
      debugPrint(
        'Erreur de préparation de la simulation : $error',
      );
      debugPrint('$stackTrace');

      if (mounted) {
        setState(() {
          _ready = true;
          _loadError = true;
        });
      }
    }
  }

  void _retryLoading() {
    setState(() {
      _ready = false;
      _loadError = false;
    });

    unawaited(_prepareQuestions());
  }

  // ============================================================
  // RECHERCHE DU PANNEAU CORRESPONDANT À LA QUESTION
  // ============================================================

  RoadSign? _findRoadSign(QuizQuestion question) {
    if (question.type != QuizQuestionType.signIdentification ||
        question.signKind == null) {
      return null;
    }

    for (final sign in _roadSigns) {
      if (sign.kind == question.signKind) {
        return sign;
      }
    }

    return null;
  }

  // ============================================================
  // CHRONOMÈTRE
  // ============================================================

  void _startTimer() {
    _timer?.cancel();

    _secondsLeft = _secondsPerQuestion;

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted || _finished) {
          timer.cancel();
          return;
        }

        if (_secondsLeft <= 1) {
          timer.cancel();
          _answer(null);
        } else {
          setState(() => _secondsLeft--);
        }
      },
    );
  }

  // ============================================================
  // VALIDATION DE LA RÉPONSE
  // ============================================================

  void _answer(int? choice) {
    if (_selected != null || _finished) return;

    _timer?.cancel();

    final question = _questions[_index];

    final isCorrect = choice == question.correctAnswer;

    ref
        .read(progressProvider.notifier)
        .recordAnswer(question.id, isCorrect);

    final user = ref.read(authSessionProvider).currentUser;

    if (user != null) {
      unawaited(
        ref
            .read(localDatabaseProvider)
            .recordAttempt(
              user.id,
              question.id,
              isCorrect,
            ),
      );
    }

    setState(() {
      _selected = choice ?? -1;

      if (isCorrect) {
        _correct++;
      }
    });

    Future<void>.delayed(
      const Duration(milliseconds: 500),
      _nextQuestion,
    );
  }

  // ============================================================
  // QUESTION SUIVANTE
  // ============================================================

  void _nextQuestion() {
    if (!mounted || _finished) return;

    if (_index == _questions.length - 1) {
      _timer?.cancel();

      final passed = _correct / _questions.length >= .8;

      if (passed) {
        ref
            .read(progressProvider.notifier)
            .awardSimulationBadge();
      }

      setState(() => _finished = true);

      return;
    }

    setState(() {
      _index++;
      _selected = null;
    });

    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ============================================================
  // INTERFACE PRINCIPALE
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(
        body: LoadingState(
          message: 'Préparation de la simulation…',
        ),
      );
    }

    if (_loadError) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Simulation d’examen'),
        ),
        body: EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Simulation indisponible',
          message: 'Les données locales n’ont pas pu être chargées.',
          actionLabel: 'Réessayer',
          onAction: _retryLoading,
        ),
      );
    }

    if (_questions.isEmpty) {
      final isAdmin =
          ref.watch(authSessionProvider).currentUser?.isAdmin ?? false;

      return Scaffold(
        appBar: AppBar(
          title: const Text('Simulation d’examen'),
        ),
        body: EmptyState(
          icon: Icons.timer_outlined,
          title: 'Aucune question disponible',
          message: isAdmin
              ? 'Crée des leçons et des questions dans l’espace administrateur.'
              : 'La simulation sera disponible lorsque des questions auront été ajoutées.',
          actionLabel: isAdmin
              ? 'Ouvrir l’administration'
              : 'Retour à l’accueil',
          actionIcon: isAdmin
              ? Icons.admin_panel_settings_rounded
              : Icons.home_rounded,
          onAction: () => context.go(
            isAdmin ? '/admin' : '/home',
          ),
        ),
      );
    }

    final passed = _correct / _questions.length >= .8;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulation d’examen'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: PagePadding(
        child: _finished
            ? _result(context, passed)
            : _question(context),
      ),
    );
  }

  // ============================================================
  // AFFICHAGE DE LA QUESTION ET DE SA PHOTO
  // ============================================================

  Widget _question(BuildContext context) {
    final question = _questions[_index];

    final ratio = _secondsLeft / _secondsPerQuestion;

    // Recherche du panneau associé à cette question.
    final roadSign = _findRoadSign(question);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),

          // Progression.
          Row(
            children: [
              Expanded(
                child: MiniProgress(
                  value: (_index + 1) / _questions.length,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${_index + 1}/${_questions.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // Chronomètre.
          AppCard(
            color: const Color(0xFFEAF4FF),
            child: Row(
              children: [
                SizedBox(
                  width: 46,
                  height: 46,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: ratio,
                        strokeWidth: 5,
                        color: _secondsLeft <= 5
                            ? const Color(0xFFE87863)
                            : AppTheme.green,
                        backgroundColor: Colors.white,
                      ),
                      Center(
                        child: Text(
                          '$_secondsLeft',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 13),
                const Expanded(
                  child: Text(
                    '15 secondes pour répondre',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 27),

          // Catégorie.
          Text(
            (_categoryTitles[question.categoryId] ??
                    question.categoryId)
                .toUpperCase(),
            style: const TextStyle(
              color: AppTheme.green,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 8),

          // Énoncé.
          Text(
            question.prompt,
            style: Theme.of(context).textTheme.headlineSmall,
          ),

          // ====================================================
          // PHOTO PERSONNALISÉE DU PANNEAU
          // ====================================================

          if (question.type ==
              QuizQuestionType.signIdentification) ...[
            const SizedBox(height: 20),

            Center(
              child: Container(
                width: 250,
                height: 225,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F6F4),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: const Color(0xFFE3E9E5),
                  ),
                ),
                child: roadSign != null
                    ? RoadSignArtwork(
                        kind: roadSign.kind,
                        size: 185,
                        semanticLabel: roadSign.name,
                        imageBytes: roadSign.imageBytes,
                      )
                    : RoadSignArtwork(
                        kind: question.signKind ??
                            RoadSignKind.stop,
                        size: 185,
                        semanticLabel: 'Illustration du panneau',
                      ),
              ),
            ),

            if (roadSign?.imageBytes != null) ...[
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Panneau issu de la bibliothèque',
                  style: TextStyle(
                    color: AppTheme.muted,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ],

          const SizedBox(height: 20),

          // ====================================================
          // RÉPONSES
          // ====================================================

          for (
            var index = 0;
            index < question.answers.length;
            index++
          ) ...[
            _SimulationAnswer(
              label: question.answers[index],
              index: index,
              selected: _selected == index,
              correct: index == question.correctAnswer,
              locked: _selected != null,
              onTap: () => _answer(index),
            ),
            const SizedBox(height: 9),
          ],

          if (_selected == -1)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Temps écoulé : réponse comptée comme incorrecte.',
                style: TextStyle(
                  color: Color(0xFFD45B4E),
                ),
              ),
            ),

          const SizedBox(height: 18),

          Text(
            'Réussite requise : 80 %',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppTheme.muted),
          ),

          const SizedBox(height: 10),
        ],
      ),
    );
  }

  // ============================================================
  // RÉSULTAT FINAL
  // ============================================================

  Widget _result(BuildContext context, bool passed) {
    return Column(
      children: [
        const Spacer(),

        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: passed
                ? const Color(0xFFFFF3D7)
                : const Color(0xFFF1F4F2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            passed
                ? Icons.workspace_premium_rounded
                : Icons.flag_rounded,
            size: 55,
            color: passed
                ? const Color(0xFFD69B22)
                : AppTheme.muted,
          ),
        ),

        const SizedBox(height: 22),

        Text(
          passed
              ? 'Simulation réussie !'
              : 'Continuez à vous entraîner',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),

        const SizedBox(height: 10),

        Text(
          '$_correct/${_questions.length} bonnes réponses · '
          '${(_correct / _questions.length * 100).round()} %',
          style: Theme.of(context).textTheme.titleMedium,
        ),

        const SizedBox(height: 15),

        Text(
          passed
              ? 'Vous avez gagné le badge « As du code » ! Il est disponible dans votre profil.'
              : 'Il faut atteindre 80 % pour obtenir le badge « As du code ».',
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: AppTheme.muted),
        ),

        const Spacer(),

        ElevatedButton(
          onPressed: () => context.go('/profile'),
          child: const Text('Voir mes récompenses'),
        ),

        const SizedBox(height: 10),

        OutlinedButton(
          onPressed: () => context.go('/home'),
          child: const Text('Retour à l’accueil'),
        ),

        const SizedBox(height: 14),
      ],
    );
  }
}

// ================================================================
// WIDGET DES RÉPONSES
// ================================================================

class _SimulationAnswer extends StatelessWidget {
  const _SimulationAnswer({
    required this.label,
    required this.index,
    required this.selected,
    required this.correct,
    required this.locked,
    required this.onTap,
  });

  final String label;
  final int index;
  final bool selected;
  final bool correct;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showCorrect = locked && correct;
    final showWrong = selected && !correct;

    final color = showCorrect
        ? AppTheme.green
        : (showWrong
            ? const Color(0xFFD45B4E)
            : const Color(0xFFE0E7E2));

    return InkWell(
      onTap: locked ? null : onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: (showCorrect || showWrong)
              ? color.withValues(alpha: .09)
              : Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: (showCorrect || showWrong)
                ? color
                : const Color(0xFFE3E9E5),
            width: (showCorrect || showWrong) ? 1.7 : 1,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: (showCorrect || showWrong)
                  ? color
                  : const Color(0xFFF1F4F2),
              child: (showCorrect || showWrong)
                  ? Icon(
                      showCorrect
                          ? Icons.check_rounded
                          : Icons.close_rounded,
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

            const SizedBox(width: 12),

            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
