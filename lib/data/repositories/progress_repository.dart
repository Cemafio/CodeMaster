import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class UserProgress {
  const UserProgress({
    this.onboardingDone = false,
    this.xp = 0,
    this.hearts = 5,
    this.streak = 0,
    this.answered = 0,
    this.correct = 0,
    this.learningSeconds = 0,
    this.wrongIds = const [],
    this.masteredIds = const [],
    this.lessonCounts = const {},
    this.badges = const [],
    this.dailyGoal = 10,
    this.dailyCorrect = 0,
    this.nickname = 'Conducteur',
    this.soundEnabled = false,
    this.lastActiveDate,
  });

  final bool onboardingDone;
  final int xp;
  final int hearts;
  final int streak;
  final int answered;
  final int correct;
  final int learningSeconds;
  final List<String> wrongIds;
  final List<String> masteredIds;
  final Map<String, int> lessonCounts;
  final List<String> badges;
  final int dailyGoal;
  final int dailyCorrect;
  final String nickname;
  final bool soundEnabled;
  final String? lastActiveDate;

  int get level => (xp ~/ 100) + 1;
  double get accuracy => answered == 0 ? 0 : correct / answered;

  factory UserProgress.fromJson(Map<String, dynamic> json) => UserProgress(
    onboardingDone: json['onboardingDone'] as bool? ?? false,
    xp: json['xp'] as int? ?? 0,
    hearts: json['hearts'] as int? ?? 5,
    streak: json['streak'] as int? ?? 0,
    answered: json['answered'] as int? ?? 0,
    correct: json['correct'] as int? ?? 0,
    learningSeconds: json['learningSeconds'] as int? ?? 0,
    wrongIds: List<String>.from(json['wrongIds'] as List? ?? const []),
    masteredIds: List<String>.from(json['masteredIds'] as List? ?? const []),
    lessonCounts: Map<String, int>.from(
      json['lessonCounts'] as Map? ?? const {},
    ),
    badges: List<String>.from(json['badges'] as List? ?? const []),
    dailyGoal: json['dailyGoal'] as int? ?? 10,
    dailyCorrect: json['dailyCorrect'] as int? ?? 0,
    nickname: json['nickname'] as String? ?? 'Conducteur',
    soundEnabled: json['soundEnabled'] as bool? ?? false,
    lastActiveDate: json['lastActiveDate'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'onboardingDone': onboardingDone,
    'xp': xp,
    'hearts': hearts,
    'streak': streak,
    'answered': answered,
    'correct': correct,
    'learningSeconds': learningSeconds,
    'wrongIds': wrongIds,
    'masteredIds': masteredIds,
    'lessonCounts': lessonCounts,
    'badges': badges,
    'dailyGoal': dailyGoal,
    'dailyCorrect': dailyCorrect,
    'nickname': nickname,
    'soundEnabled': soundEnabled,
    'lastActiveDate': lastActiveDate,
  };

  UserProgress copyWith({
    bool? onboardingDone,
    int? xp,
    int? hearts,
    int? streak,
    int? answered,
    int? correct,
    int? learningSeconds,
    List<String>? wrongIds,
    List<String>? masteredIds,
    Map<String, int>? lessonCounts,
    List<String>? badges,
    int? dailyGoal,
    int? dailyCorrect,
    String? nickname,
    bool? soundEnabled,
    String? lastActiveDate,
  }) => UserProgress(
    onboardingDone: onboardingDone ?? this.onboardingDone,
    xp: xp ?? this.xp,
    hearts: hearts ?? this.hearts,
    streak: streak ?? this.streak,
    answered: answered ?? this.answered,
    correct: correct ?? this.correct,
    learningSeconds: learningSeconds ?? this.learningSeconds,
    wrongIds: wrongIds ?? this.wrongIds,
    masteredIds: masteredIds ?? this.masteredIds,
    lessonCounts: lessonCounts ?? this.lessonCounts,
    badges: badges ?? this.badges,
    dailyGoal: dailyGoal ?? this.dailyGoal,
    dailyCorrect: dailyCorrect ?? this.dailyCorrect,
    nickname: nickname ?? this.nickname,
    soundEnabled: soundEnabled ?? this.soundEnabled,
    lastActiveDate: lastActiveDate ?? this.lastActiveDate,
  );
}

abstract interface class ProgressRepository {
  Future<UserProgress> load();
  Future<void> save(UserProgress progress);
}

Future<void> resetCourseProgress(SharedPreferences preferences) async {
  final progressKeys = preferences
      .getKeys()
      .where((key) => key.startsWith('codemaster.progress.v1'))
      .toList();
  for (final key in progressKeys) {
    final raw = preferences.getString(key);
    if (raw == null) continue;
    try {
      final json = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final previous = UserProgress.fromJson(json);
      final progress = UserProgress(
        onboardingDone: previous.onboardingDone,
        dailyGoal: previous.dailyGoal,
        nickname: previous.nickname,
        soundEnabled: previous.soundEnabled,
      );
      await preferences.setString(key, jsonEncode(progress.toJson()));
    } on FormatException {
      continue;
    } on TypeError {
      continue;
    }
  }
}

class SharedPreferencesProgressRepository implements ProgressRepository {
  SharedPreferencesProgressRepository(this._preferences, {String? accountScope})
    : _key = accountScope == null
          ? 'codemaster.progress.v1'
          : 'codemaster.progress.v1.$accountScope';

  final SharedPreferences _preferences;
  final String _key;

  @override
  Future<UserProgress> load() async {
    final raw = _preferences.getString(_key);
    if (raw == null) return const UserProgress();
    try {
      final loaded = UserProgress.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      final today = _dateKey(DateTime.now());
      if (loaded.lastActiveDate == null || loaded.lastActiveDate == today) {
        return loaded;
      }
      final last = DateTime.tryParse('${loaded.lastActiveDate}T00:00:00Z');
      final now = DateTime.parse('${today}T00:00:00Z');
      final remains = last != null && now.difference(last).inDays == 1;
      final refreshed = loaded.copyWith(
        dailyCorrect: 0,
        streak: remains ? loaded.streak : 0,
      );
      await save(refreshed);
      return refreshed;
    } on FormatException {
      return const UserProgress();
    } on TypeError {
      return const UserProgress();
    }
  }

  @override
  Future<void> save(UserProgress progress) async {
    await _preferences.setString(_key, jsonEncode(progress.toJson()));
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
