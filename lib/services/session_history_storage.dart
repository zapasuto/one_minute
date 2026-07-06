import 'package:one_minute/models/session.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class SessionHistoryStorage {
  static const _databaseName = 'one_minute.db';
  static const _databaseVersion = 1;
  static const _sessionsTable = 'sessions';

  Future<Database>? _databaseFuture;

  Future<Database> get _database {
    return _databaseFuture ??= _openDatabase();
  }

  Future<Database> _openDatabase() async {
    final databasesPath = await getDatabasesPath();
    final databasePath = path.join(databasesPath, _databaseName);

    return openDatabase(
      databasePath,
      version: _databaseVersion,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE $_sessionsTable (
            id TEXT PRIMARY KEY,
            activity_id TEXT NOT NULL,
            started_at TEXT NOT NULL,
            ended_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> saveSession(Session session) async {
    final endedAt = session.endedAt;
    if (endedAt == null) {
      throw ArgumentError('実行中Sessionは履歴として保存できません。');
    }
    if (session.id.trim().isEmpty || session.activityId.trim().isEmpty) {
      throw ArgumentError('SessionのIDは空にできません。');
    }

    final database = await _database;
    await database.insert(_sessionsTable, {
      'id': session.id,
      'activity_id': session.activityId,
      'started_at': session.startedAt.toIso8601String(),
      'ended_at': endedAt.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Session>> loadSessions() async {
    final database = await _database;
    final rows = await database.query(
      _sessionsTable,
      orderBy: 'started_at ASC',
    );
    final sessions = <Session>[];

    for (final row in rows) {
      final id = row['id'];
      final activityId = row['activity_id'];
      final startedAtValue = row['started_at'];
      final endedAtValue = row['ended_at'];

      if (id is! String ||
          id.trim().isEmpty ||
          activityId is! String ||
          activityId.trim().isEmpty ||
          startedAtValue is! String ||
          endedAtValue is! String) {
        continue;
      }

      final startedAt = DateTime.tryParse(startedAtValue);
      final endedAt = DateTime.tryParse(endedAtValue);
      if (startedAt == null || endedAt == null) {
        continue;
      }

      sessions.add(
        Session(
          id: id,
          activityId: activityId,
          startedAt: startedAt,
          endedAt: endedAt,
        ),
      );
    }

    return sessions;
  }
}
