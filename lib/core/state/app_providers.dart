import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/learning_models.dart';
import '../../data/repositories/local_database.dart';

final localDatabaseProvider = Provider<LocalDatabase>(
  (ref) => throw UnimplementedError('La base locale doit être injectée.'),
);

final authSessionProvider = Provider<AuthSession>(
  (ref) => throw UnimplementedError('La session doit être injectée.'),
);

final categoriesProvider = FutureProvider<List<LearningCategory>>(
  (ref) => ref.watch(localDatabaseProvider).loadCategories(),
);

final roadSignsProvider = FutureProvider<List<RoadSign>>(
  (ref) => ref.watch(localDatabaseProvider).loadRoadSigns(),
);

final lessonsProvider = FutureProvider<List<Lesson>>(
  (ref) => ref.watch(localDatabaseProvider).loadLessons(),
);

final lessonQuestionsProvider =
    FutureProvider.family<
      List<QuizQuestion>,
      ({String categoryId, String? lessonId})
    >((ref, filter) {
      return ref
          .watch(localDatabaseProvider)
          .loadQuestions(
            categoryId: filter.categoryId,
            lessonId: filter.lessonId,
          );
    });

final allQuestionsProvider = FutureProvider<List<QuizQuestion>>(
  (ref) => ref.watch(localDatabaseProvider).loadQuestions(),
);

final databaseSummaryProvider = FutureProvider<DatabaseSummary>(
  (ref) => ref.watch(localDatabaseProvider).loadSummary(),
);

final adminUsersProvider = FutureProvider<List<Map<String, Object?>>>(
  (ref) => ref.watch(localDatabaseProvider).loadUserSummaries(),
);
