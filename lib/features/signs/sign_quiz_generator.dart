import 'dart:math';

import '../../data/models/learning_models.dart';

/// Les trois sortes de questions générées à partir d'un panneau.
enum SignQuestionKind { meaning, name, category }

class SignQuizQuestion {
  const SignQuizQuestion({
    required this.sign,
    required this.kind,
    required this.prompt,
    required this.answers,
    required this.correctIndex,
  });

  /// Le panneau exact de la bibliothèque (avec sa photo éventuelle).
  final RoadSign sign;
  final SignQuestionKind kind;
  final String prompt;
  final List<String> answers;
  final int correctIndex;

  String get correctAnswer => answers[correctIndex];
}

// Répartition : surtout "signification" et "nom", un peu de "catégorie".
const _pattern = <SignQuestionKind>[
  SignQuestionKind.meaning,
  SignQuestionKind.name,
  SignQuestionKind.meaning,
  SignQuestionKind.category,
  SignQuestionKind.name,
];

String _norm(String value) => value.trim().toLowerCase();

String _textFor(RoadSign sign, SignQuestionKind kind) => switch (kind) {
  SignQuestionKind.meaning => sign.meaning.trim(),
  SignQuestionKind.name => sign.name.trim(),
  SignQuestionKind.category => sign.category.trim(),
};

String _promptFor(SignQuestionKind kind) => switch (kind) {
  SignQuestionKind.meaning => 'Que signifie ce panneau ?',
  SignQuestionKind.name => 'Comment s’appelle ce panneau ?',
  SignQuestionKind.category => 'De quelle catégorie fait partie ce panneau ?',
};

SignQuizQuestion? _build(
  RoadSign sign,
  SignQuestionKind kind,
  List<RoadSign> all,
  Random rnd,
) {
  final correct = _textFor(sign, kind);
  if (correct.isEmpty) return null;

  final List<String> candidates;
  if (kind == SignQuestionKind.category) {
    candidates = {for (final s in all) s.category.trim()}.toList()
      ..shuffle(rnd);
  } else {
    final others = all.where((s) => s.id != sign.id).toList()..shuffle(rnd);
    // Les panneaux de la même catégorie en premier : les pièges sont crédibles.
    final sameCategory = others.where((s) => s.category == sign.category);
    final rest = others.where((s) => s.category != sign.category);
    candidates = [
      ...sameCategory,
      ...rest,
    ].map((s) => _textFor(s, kind)).toList();
  }

  final seen = <String>{_norm(correct)};
  final distractors = <String>[];
  for (final text in candidates) {
    if (text.isEmpty || !seen.add(_norm(text))) continue;
    distractors.add(text);
    if (distractors.length == 3) break;
  }
  if (distractors.isEmpty) return null;

  final answers = [correct, ...distractors]..shuffle(rnd);
  return SignQuizQuestion(
    sign: sign,
    kind: kind,
    prompt: _promptFor(kind),
    answers: answers,
    correctIndex: answers.indexOf(correct),
  );
}

/// Génère un quiz à partir de la bibliothèque.
///
/// [all] sert à fabriquer les mauvaises réponses. [subjects] limite les
/// panneaux interrogés (par exemple ceux qui ont une photo, ou les panneaux
/// ratés). Un panneau n'est interrogé qu'une seule fois par quiz.
List<SignQuizQuestion> generateSignQuiz({
  required List<RoadSign> all,
  List<RoadSign>? subjects,
  int count = 10,
  Random? random,
}) {
  final rnd = random ?? Random();
  final source = List<RoadSign>.of(subjects ?? all)..shuffle(rnd);
  final questions = <SignQuizQuestion>[];
  var turn = rnd.nextInt(_pattern.length);
  for (final sign in source) {
    if (questions.length >= count) break;
    for (var i = 0; i < _pattern.length; i++) {
      final kind = _pattern[(turn + i) % _pattern.length];
      final question = _build(sign, kind, all, rnd);
      if (question != null) {
        questions.add(question);
        break;
      }
    }
    turn++;
  }
  return questions;
}