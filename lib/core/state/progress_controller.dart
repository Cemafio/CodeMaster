import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/progress_repository.dart';

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => throw UnimplementedError('Le repository local doit être injecté.'),
);

final progressProvider =
    StateNotifierProvider<ProgressController, UserProgress>(
      (ref) => ProgressController(ref.watch(progressRepositoryProvider)),
    );

class ProgressController extends StateNotifier<UserProgress> {
  ProgressController(
    this._repository, [
    UserProgress initial = const UserProgress(),
  ]) : super(initial);

  ProgressRepository _repository;

  Future<void> switchRepository(ProgressRepository repository) async {
    _repository = repository;
    state = await repository.load();
  }

  void _commit(UserProgress next) {
    state = next;
    unawaited(_repository.save(next));
  }

  void finishOnboarding() => _commit(state.copyWith(onboardingDone: true));

  void recordAnswer(String questionId, bool isCorrect) {
    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final isNewDay = state.lastActiveDate != today;
    var nextStreak = state.streak;
    if (isNewDay) {
      final yesterday = now.subtract(const Duration(days: 1));
      final yesterdayKey =
          '${yesterday.year.toString().padLeft(4, '0')}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
      nextStreak = state.lastActiveDate == yesterdayKey ? state.streak + 1 : 1;
    }
    final wrong = [...state.wrongIds];
    final mastered = [...state.masteredIds];
    if (isCorrect) {
      wrong.remove(questionId);
      if (!mastered.contains(questionId)) mastered.add(questionId);
    } else if (!wrong.contains(questionId)) {
      wrong.add(questionId);
    }
    final earned = isCorrect ? 10 : 0;
    final nextCorrect = state.correct + (isCorrect ? 1 : 0);
    final badges = [...state.badges];
    if (nextCorrect >= 1 && !badges.contains('premier_pas')) {
      badges.add('premier_pas');
    }
    if (nextCorrect >= 10 && !badges.contains('observateur')) {
      badges.add('observateur');
    }
    if (nextCorrect >= 50 && !badges.contains('as_du_volant')) {
      badges.add('as_du_volant');
    }
    _commit(
      state.copyWith(
        xp: state.xp + earned,
        hearts: isCorrect ? state.hearts : (state.hearts - 1).clamp(0, 5),
        streak: nextStreak,
        answered: state.answered + 1,
        correct: nextCorrect,
        dailyCorrect: (isNewDay ? 0 : state.dailyCorrect) + (isCorrect ? 1 : 0),
        lastActiveDate: today,
        wrongIds: wrong,
        masteredIds: mastered,
        badges: badges,
      ),
    );
  }

  void finishQuiz(
    String categoryId,
    int elapsedSeconds, {
    required bool passed,
  }) {
    final counts = {...state.lessonCounts};
    if (passed) {
      counts[categoryId] = (counts[categoryId] ?? 0) + 1;
    }
    final streakBadges = [...state.badges];
    if (passed && !streakBadges.contains('premiere_lecon')) {
      streakBadges.add('premiere_lecon');
    }
    _commit(
      state.copyWith(
        lessonCounts: counts,
        learningSeconds: state.learningSeconds + elapsedSeconds,
        xp: state.xp + (passed ? 20 : 0),
        badges: streakBadges,
      ),
    );
  }

  void setDailyGoal(int value) =>
      _commit(state.copyWith(dailyGoal: value.clamp(5, 30)));
  void setNickname(String value) => _commit(
    state.copyWith(
      nickname: value.trim().isEmpty ? 'Conducteur' : value.trim(),
    ),
  );
  void setSoundEnabled(bool value) =>
      _commit(state.copyWith(soundEnabled: value));
  void restoreHearts() => _commit(state.copyWith(hearts: 5));

  void awardSimulationBadge() {
    if (state.badges.contains('simulation_80')) return;
    _commit(state.copyWith(badges: [...state.badges, 'simulation_80']));
  }
}
