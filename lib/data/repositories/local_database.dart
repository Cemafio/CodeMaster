import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

import '../mock/demo_content.dart';
import '../models/learning_models.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final int id;
  final String name;
  final String email;
  final String role;

  bool get isAdmin => role == 'admin';

  factory AuthUser.fromRow(Map<String, Object?> row) => AuthUser(
    id: row['id']! as int,
    name: row['name']! as String,
    email: row['email']! as String,
    role: row['role']! as String,
  );
}

class DatabaseSummary {
  const DatabaseSummary({
    required this.users,
    required this.categories,
    required this.lessons,
    required this.questions,
    required this.attempts,
  });

  final int users;
  final int categories;
  final int lessons;
  final int questions;
  final int attempts;
}

class AuthSession extends ChangeNotifier {
  AuthSession({
    required this.database,
    required this.preferences,
    AuthUser? initialUser,
    this.onboardingDone = false,
  }) : currentUser = initialUser;

  final LocalDatabase database;
  final SharedPreferences preferences;
  AuthUser? currentUser;
  bool onboardingDone;

  void notifySessionChanged({bool? onboardingDone}) {
    if (onboardingDone != null) this.onboardingDone = onboardingDone;
    notifyListeners();
  }

  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = await database.signUp(
      name: name,
      email: email,
      password: password,
      preferences: preferences,
    );
    currentUser = user;
    return user;
  }

  Future<bool> signIn({required String email, required String password}) async {
    final user = await database.signIn(
      email: email,
      password: password,
      preferences: preferences,
    );
    if (user == null) return false;
    currentUser = user;
    return true;
  }

  Future<void> signOut() async {
    await database.signOut(preferences);
    currentUser = null;
    onboardingDone = false;
    notifyListeners();
  }
}

class LocalDatabase {
  LocalDatabase._(this.db, {required this.didClearTrainingContent});

  final Database db;
  final bool didClearTrainingContent;
  static const _sessionKey = 'codemaster.auth.user_id';

  static Future<LocalDatabase> open() async {
    final isDesktop =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.macOS);
    if (isDesktop) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final directory = await getApplicationSupportDirectory();
      final filePath = p.join(directory.path, 'codemaster.db');
      var didClearTrainingContent = false;
      final database = await openDatabase(
        filePath,
        version: 4,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          didClearTrainingContent = true;
          await _createSchema(db, version);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          didClearTrainingContent = oldVersion < 2;
          await _upgradeSchema(db, oldVersion, newVersion);
        },
      );
      final store = LocalDatabase._(
        database,
        didClearTrainingContent: didClearTrainingContent,
      );
      await store._ensureCategories();
      return store;
    }
    final directory = await getDatabasesPath();
    var didClearTrainingContent = false;
    final database = await openDatabase(
      p.join(directory, 'codemaster.db'),
      version: 4,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        didClearTrainingContent = true;
        await _createSchema(db, version);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        didClearTrainingContent = oldVersion < 2;
        await _upgradeSchema(db, oldVersion, newVersion);
      },
    );
    final store = LocalDatabase._(
      database,
      didClearTrainingContent: didClearTrainingContent,
    );
    await store._ensureCategories();
    return store;
  }

  static Future<void> _upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.delete('questions');
      await db.delete('lessons');
      await db.delete('answer_attempts');
    }
    if (oldVersion < 3) {
      await _createRoadSignsTable(db);
      await _seedRoadSigns(db);
    }
    if (oldVersion >= 3 && oldVersion < 4) {
      await db.execute('ALTER TABLE road_signs ADD COLUMN image_bytes BLOB');
    }
  }

  static Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL COLLATE NOCASE UNIQUE,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        role TEXT NOT NULL CHECK (role IN ('admin', 'user')),
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        subtitle TEXT NOT NULL,
        icon TEXT NOT NULL,
        color_value INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE lessons (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        lesson_order INTEGER NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');
    await db.execute('''
      CREATE TABLE questions (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
        lesson_id TEXT REFERENCES lessons(id) ON DELETE CASCADE,
        prompt TEXT NOT NULL,
        answers_json TEXT NOT NULL,
        correct_answer INTEGER NOT NULL,
        explanation TEXT NOT NULL,
        difficulty INTEGER NOT NULL DEFAULT 1,
        type TEXT NOT NULL,
        sign_kind TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE answer_attempts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        question_id TEXT NOT NULL,
        is_correct INTEGER NOT NULL,
        answered_at TEXT NOT NULL
      )
    ''');
    await _createRoadSignsTable(db);
    await _seedRoadSigns(db);
  }

  static Future<void> _createRoadSignsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE road_signs (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        meaning TEXT NOT NULL,
        explanation TEXT NOT NULL,
        category TEXT NOT NULL,
        kind TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        image_bytes BLOB
      )
    ''');
  }

  static Future<void> _seedRoadSigns(DatabaseExecutor db) async {
    for (final sign in roadSigns) {
      await db.insert('road_signs', {
        'id': sign.kind.name,
        'name': sign.name,
        'meaning': sign.meaning,
        'explanation': sign.explanation,
        'category': sign.category,
        'kind': sign.kind.name,
        'color_value': sign.colorValue,
        'image_bytes': sign.imageBytes,
      });
    }
  }

  Future<void> _ensureCategories() async {
    final seeded = await db.query('categories', limit: 1);
    if (seeded.isNotEmpty) return;
    await db.transaction((txn) async {
      for (final category in categories) {
        await txn.insert('categories', {
          'id': category.id,
          'title': category.title,
          'subtitle': category.subtitle,
          'icon': category.icon,
          'color_value': category.colorValue,
        });
      }
    });
  }

  Future<AuthUser?> restoreSession(SharedPreferences preferences) async {
    final id = preferences.getInt(_sessionKey);
    if (id == null) return null;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) {
      await preferences.remove(_sessionKey);
      return null;
    }
    return AuthUser.fromRow(rows.first);
  }

  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String password,
    required SharedPreferences preferences,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final salt = _createSalt();
    final passwordHash = await compute(_derivePasswordHash, [salt, password]);
    final user = await db.transaction<AuthUser>((txn) async {
      final count = Sqflite.firstIntValue(
        await txn.rawQuery('SELECT COUNT(*) FROM users'),
      )!;
      final id = await txn.insert('users', {
        'name': name.trim(),
        'email': normalizedEmail,
        'password_hash': passwordHash,
        'salt': salt,
        'role': count == 0 ? 'admin' : 'user',
        'created_at': DateTime.now().toIso8601String(),
      });
      return AuthUser(
        id: id,
        name: name.trim(),
        email: normalizedEmail,
        role: count == 0 ? 'admin' : 'user',
      );
    });
    await preferences.setInt(_sessionKey, user.id);
    return user;
  }

  Future<AuthUser?> signIn({
    required String email,
    required String password,
    required SharedPreferences preferences,
  }) async {
    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    final submittedHash = await compute(_derivePasswordHash, [
      row['salt']! as String,
      password,
    ]);
    if (row['password_hash'] != submittedHash) {
      return null;
    }
    final user = AuthUser.fromRow(row);
    await preferences.setInt(_sessionKey, user.id);
    return user;
  }

  Future<void> signOut(SharedPreferences preferences) async {
    await preferences.remove(_sessionKey);
  }

  Future<List<LearningCategory>> loadCategories() async {
    final rows = await db.query('categories', orderBy: 'title COLLATE NOCASE');
    return rows
        .map(
          (row) => LearningCategory(
            id: row['id']! as String,
            title: row['title']! as String,
            subtitle: row['subtitle']! as String,
            icon: row['icon']! as String,
            colorValue: row['color_value']! as int,
          ),
        )
        .toList();
  }

  Future<List<RoadSign>> loadRoadSigns() async {
    final rows = await db.query(
      'road_signs',
      orderBy: 'category, name COLLATE NOCASE',
    );
    return rows
        .map(
          (row) => RoadSign(
            id: row['id']! as String,
            name: row['name']! as String,
            meaning: row['meaning']! as String,
            explanation: row['explanation']! as String,
            category: row['category']! as String,
            kind: RoadSignKind.values.firstWhere(
              (kind) => kind.name == row['kind'],
              orElse: () => RoadSignKind.stop,
            ),
            colorValue: row['color_value']! as int,
            imageBytes: row['image_bytes'] as Uint8List?,
          ),
        )
        .toList();
  }

  Future<void> saveRoadSign(RoadSign sign) async {
    final id = sign.id.isEmpty
        ? 'sign_${DateTime.now().microsecondsSinceEpoch}'
        : sign.id;
    await db.insert('road_signs', {
      'id': id,
      'name': sign.name,
      'meaning': sign.meaning,
      'explanation': sign.explanation,
      'category': sign.category,
      'kind': sign.kind.name,
      'color_value': sign.colorValue,
      'image_bytes': sign.imageBytes,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteRoadSign(String id) async {
    await db.delete('road_signs', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Lesson>> loadLessons({String? categoryId}) async {
    final where = categoryId == null ? '' : 'WHERE l.category_id = ?';
    final rows = await db.rawQuery('''
      SELECT l.*, (SELECT COUNT(*) FROM questions q WHERE q.lesson_id = l.id) AS question_count
      FROM lessons l $where
      ORDER BY l.category_id, l.lesson_order, l.title COLLATE NOCASE
    ''', categoryId == null ? null : [categoryId]);
    return rows.map(_lessonFromRow).toList();
  }

  Future<List<QuizQuestion>> loadQuestions({
    String? categoryId,
    String? lessonId,
  }) async {
    final clauses = <String>[];
    final args = <Object?>[];
    if (categoryId != null) {
      clauses.add('category_id = ?');
      args.add(categoryId);
    }
    if (lessonId != null) {
      clauses.add('lesson_id = ?');
      args.add(lessonId);
    }
    final rows = await db.query(
      'questions',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'category_id, id',
    );
    return rows.map(_questionFromRow).toList();
  }

  Future<void> saveLesson(Lesson lesson) async {
    final values = {
      'id': lesson.id,
      'category_id': lesson.categoryId,
      'title': lesson.title,
      'description': lesson.description,
      'difficulty': lesson.difficulty,
      'lesson_order': lesson.order,
    };
    final existing = await db.query(
      'lessons',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [lesson.id],
    );
    if (existing.isEmpty) {
      await db.insert('lessons', values);
    } else {
      await db.update(
        'lessons',
        values,
        where: 'id = ?',
        whereArgs: [lesson.id],
      );
      await db.update(
        'questions',
        {'category_id': lesson.categoryId},
        where: 'lesson_id = ?',
        whereArgs: [lesson.id],
      );
    }
  }

  Future<void> deleteLesson(String id) async {
    await db.delete('lessons', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> saveQuestion(QuizQuestion question, {String? lessonId}) async {
    final values = {
      'id': question.id,
      'category_id': question.categoryId,
      'lesson_id': lessonId,
      'prompt': question.prompt,
      'answers_json': jsonEncode(question.answers),
      'correct_answer': question.correctAnswer,
      'explanation': question.explanation,
      'difficulty': question.difficulty,
      'type': question.type.name,
      'sign_kind': question.signKind?.name,
    };
    final existing = await db.query(
      'questions',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [question.id],
    );
    if (existing.isEmpty) {
      await db.insert('questions', values);
    } else {
      await db.update(
        'questions',
        values,
        where: 'id = ?',
        whereArgs: [question.id],
      );
    }
  }

  Future<void> deleteQuestion(String id) async {
    await db.delete('questions', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> recordAttempt(
    int userId,
    String questionId,
    bool correct,
  ) async {
    await db.insert('answer_attempts', {
      'user_id': userId,
      'question_id': questionId,
      'is_correct': correct ? 1 : 0,
      'answered_at': DateTime.now().toIso8601String(),
    });
  }

  Future<DatabaseSummary> loadSummary() async {
    Future<int> count(String table) async =>
        Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM $table'),
        ) ??
        0;
    return DatabaseSummary(
      users: await count('users'),
      categories: await count('categories'),
      lessons: await count('lessons'),
      questions: await count('questions'),
      attempts: await count('answer_attempts'),
    );
  }

  Future<bool> hasUsers() async =>
      (Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM users')) ??
          0) >
      0;

  Future<List<Map<String, Object?>>> loadUserSummaries() => db.rawQuery('''
    SELECT u.id, u.name, u.email, u.role, u.created_at,
      COUNT(a.id) AS attempts,
      COALESCE(SUM(a.is_correct), 0) AS correct
    FROM users u LEFT JOIN answer_attempts a ON a.user_id = u.id
    GROUP BY u.id ORDER BY u.created_at DESC
  ''');

  String _createSalt() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Lesson _lessonFromRow(Map<String, Object?> row) => Lesson(
    id: row['id']! as String,
    categoryId: row['category_id']! as String,
    title: row['title']! as String,
    description: row['description']! as String,
    difficulty: row['difficulty']! as String,
    questionCount: row['question_count']! as int,
    order: row['lesson_order']! as int,
  );

  QuizQuestion _questionFromRow(Map<String, Object?> row) {
    final type = QuizQuestionType.values.firstWhere(
      (value) => value.name == row['type'],
      orElse: () => QuizQuestionType.multipleSelect,
    );
    final signName = row['sign_kind'] as String?;
    RoadSignKind? signKind;
    for (final value in RoadSignKind.values) {
      if (value.name == signName) signKind = value;
    }
    return QuizQuestion(
      id: row['id']! as String,
      categoryId: row['category_id']! as String,
      prompt: row['prompt']! as String,
      answers: List<String>.from(
        jsonDecode(row['answers_json']! as String) as List,
      ),
      correctAnswer: row['correct_answer']! as int,
      explanation: row['explanation']! as String,
      difficulty: row['difficulty']! as int,
      type: type,
      signKind: signKind,
    );
  }

  Future<void> saveCategory(LearningCategory category) async {
    final existing = await db.query(
      'categories',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [category.id],
      limit: 1,
    );

    final values = {
      'id': category.id,
      'title': category.title,
      'subtitle': category.subtitle,
      'icon': category.icon,
      'color_value': category.colorValue,
    };

    if (existing.isEmpty) {
      await db.insert('categories', values);
    } else {
      await db.update(
        'categories',
        values,
        where: 'id = ?',
        whereArgs: [category.id],
      );
    }
  }

  Future<void> deleteCategory(String id) async {
    await db.transaction((txn) async {
      final lessonCount =
          Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM lessons WHERE category_id = ?',
              [id],
            ),
          ) ??
          0;

      final questionCount =
          Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM questions WHERE category_id = ?',
              [id],
            ),
          ) ??
          0;

      if (lessonCount > 0 || questionCount > 0) {
        throw StateError(
          'Impossible de supprimer cette catégorie : '
          'elle contient encore des leçons ou des questions.',
        );
      }

      final categoryCount =
          Sqflite.firstIntValue(
            await txn.rawQuery('SELECT COUNT(*) FROM categories'),
          ) ??
          0;

      if (categoryCount <= 1) {
        throw StateError('Tu dois conserver au moins une catégorie.');
      }

      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
  }
}

String _derivePasswordHash(List<String> values) {
  final salt = utf8.encode(values[0]);
  final password = utf8.encode(values[1]);
  final hmac = Hmac(sha256, password);
  final first = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final derived = first.toList();
  var block = first;
  for (var iteration = 1; iteration < 60000; iteration++) {
    block = hmac.convert(block).bytes;
    for (var index = 0; index < derived.length; index++) {
      derived[index] ^= block[index];
    }
  }
  return derived.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}
