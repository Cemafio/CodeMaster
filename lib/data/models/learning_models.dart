import 'dart:typed_data';

enum LessonStatus { completed, available, locked }

class LearningCategory {
  const LearningCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colorValue,
  });

  final String id;
  final String title;
  final String subtitle;
  final String icon;
  final int colorValue;
}

class Lesson {
  const Lesson({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.difficulty,
    required this.questionCount,
    required this.order,
  });

  final String id;
  final String categoryId;
  final String title;
  final String description;
  final String difficulty;
  final int questionCount;
  final int order;
}

enum QuizQuestionType {
  multipleChoice,
  trueFalse,
  signIdentification,
  situation,
}

enum RoadSignKind {
  dangerCurve,
  slipperyRoad,
  noEntry,
  speedLimit,
  straightAhead,
  cycleTrack,
  parking,
  pedestrianCrossing,
  stop,
  yield,
}

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.categoryId,
    required this.prompt,
    required this.answers,
    required this.correctAnswer,
    required this.explanation,
    required this.difficulty,
    this.type = QuizQuestionType.multipleChoice,
    this.signKind,
  });

  final String id;
  final String categoryId;
  final String prompt;
  final List<String> answers;
  final int correctAnswer;
  final String explanation;
  final int difficulty;
  final QuizQuestionType type;
  final RoadSignKind? signKind;
}

class RoadSign {
  const RoadSign({
    this.id = '',
    required this.name,
    required this.meaning,
    required this.explanation,
    required this.category,
    required this.kind,
    required this.colorValue,
    this.imageBytes,
  });

  final String id;
  final String name;
  final String meaning;
  final String explanation;
  final String category;
  final RoadSignKind kind;
  final int colorValue;
  final Uint8List? imageBytes;
}
