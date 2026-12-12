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
  // multipleChoice,
  trueFalse,
  signIdentification,
  situation,
  multipleSelect,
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
    this.type = QuizQuestionType.multipleSelect,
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
int encodeCorrectSet(Set<int> selected) =>
    selected.fold<int>(0, (mask, i) => mask | (1 << i));

extension QuizQuestionSelection on QuizQuestion {
  bool get isMultiSelect => type == QuizQuestionType.multipleSelect;

  /// Indices des bonnes réponses (une seule pour les autres types).
  Set<int> get correctSet => isMultiSelect
      ? {
          for (var i = 0; i < answers.length; i++)
            if (((correctAnswer >> i) & 1) == 1) i,
        }
      : {correctAnswer};

  /// Vrai si la sélection de l'élève est exactement la bonne.
  bool isCorrectSelection(Set<int> selected) {
    final expected = correctSet;
    return selected.length == expected.length && selected.containsAll(expected);
  }
}
