import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:intl/intl.dart';
import '../models/task.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('pomodoro_tasks.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 5,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const integerType = 'INTEGER NOT NULL';

    await db.execute('''
CREATE TABLE tasks (
  id $idType,
  name $textType,
  completedSessions $integerType,
  work_preset INTEGER NOT NULL DEFAULT 25,
  break_preset INTEGER NOT NULL DEFAULT 5,
  remaining_seconds INTEGER NOT NULL DEFAULT 1500,
  is_work_phase INTEGER NOT NULL DEFAULT 1,
  target_loops INTEGER NOT NULL DEFAULT 1,
  completed_loops INTEGER NOT NULL DEFAULT 0
)
''');

    await db.execute('''
CREATE TABLE session_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  task_id TEXT NOT NULL,
  duration_minutes INTEGER NOT NULL,
  completed_at TEXT NOT NULL,
  FOREIGN KEY (task_id) REFERENCES tasks (id) ON DELETE CASCADE
)
''');

    await db.execute('''
CREATE TABLE focus_sessions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  task_id TEXT NOT NULL,
  start_time TEXT NOT NULL,
  end_time TEXT NOT NULL,
  duration_seconds INTEGER NOT NULL,
  FOREIGN KEY (task_id) REFERENCES tasks (id) ON DELETE CASCADE
)
''');
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
CREATE TABLE session_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  task_id TEXT NOT NULL,
  duration_minutes INTEGER NOT NULL,
  completed_at TEXT NOT NULL,
  FOREIGN KEY (task_id) REFERENCES tasks (id) ON DELETE CASCADE
)
''');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE tasks ADD COLUMN work_preset INTEGER NOT NULL DEFAULT 25');
      await db.execute('ALTER TABLE tasks ADD COLUMN break_preset INTEGER NOT NULL DEFAULT 5');
      await db.execute('ALTER TABLE tasks ADD COLUMN remaining_seconds INTEGER NOT NULL DEFAULT 1500');
      await db.execute('ALTER TABLE tasks ADD COLUMN is_work_phase INTEGER NOT NULL DEFAULT 1');
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE tasks ADD COLUMN target_loops INTEGER NOT NULL DEFAULT 1');
      await db.execute('ALTER TABLE tasks ADD COLUMN completed_loops INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 5) {
      await db.execute('''
CREATE TABLE focus_sessions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  task_id TEXT NOT NULL,
  start_time TEXT NOT NULL,
  end_time TEXT NOT NULL,
  duration_seconds INTEGER NOT NULL,
  FOREIGN KEY (task_id) REFERENCES tasks (id) ON DELETE CASCADE
)
''');
    }
  }

  // --- Task Methods ---

  Future<void> insertTask(Task task) async {
    final db = await instance.database;
    await db.insert(
      'tasks',
      {
        'id': task.id,
        'name': task.name,
        'completedSessions': task.completedSessions,
        'work_preset': task.workPreset,
        'break_preset': task.breakPreset,
        'remaining_seconds': task.remainingSeconds,
        'is_work_phase': task.isWorkPhase ? 1 : 0,
        'target_loops': task.targetLoops,
        'completed_loops': task.completedLoops,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Task>> getTasks() async {
    final db = await instance.database;
    final result = await db.query('tasks');

    return result.map((json) => Task(
      id: json['id'] as String,
      name: json['name'] as String,
      completedSessions: json['completedSessions'] as int,
      workPreset: json['work_preset'] as int? ?? 25,
      breakPreset: json['break_preset'] as int? ?? 5,
      remainingSeconds: json['remaining_seconds'] as int? ?? 1500,
      isWorkPhase: (json['is_work_phase'] as int? ?? 1) == 1,
      targetLoops: json['target_loops'] as int? ?? 1,
      completedLoops: json['completed_loops'] as int? ?? 0,
    )).toList();
  }

  Future<void> updateTask(Task task) async {
    final db = await instance.database;
    await db.update(
      'tasks',
      {
        'id': task.id,
        'name': task.name,
        'completedSessions': task.completedSessions,
        'work_preset': task.workPreset,
        'break_preset': task.breakPreset,
        'remaining_seconds': task.remainingSeconds,
        'is_work_phase': task.isWorkPhase ? 1 : 0,
        'target_loops': task.targetLoops,
        'completed_loops': task.completedLoops,
      },
      where: 'id = ?',
      whereArgs: [task.id],
    );
  }

  Future<void> deleteTask(String id) async {
    final db = await instance.database;
    await db.delete(
      'tasks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Analytics Methods ---

  Future<void> insertSession(String taskId, int durationMinutes) async {
    try {
      final db = await instance.database;
      final now = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
      await db.insert(
        'session_history',
        {
          'task_id': taskId,
          'duration_minutes': durationMinutes,
          'completed_at': now,
        }
      );
      print('DatabaseService: Successfully inserted session into history');
    } catch (e) {
      print('DatabaseService: Error inserting session - $e');
    }
  }

  Future<void> insertFocusSession(String taskId, DateTime startTime, DateTime endTime, int durationSeconds) async {
    try {
      final db = await instance.database;
      
      await db.insert(
        'focus_sessions',
        {
          'task_id': taskId,
          'start_time': startTime.toIso8601String(),
          'end_time': endTime.toIso8601String(),
          'duration_seconds': durationSeconds,
        }
      );
      print('DatabaseService: Successfully inserted focus session');
    } catch (e) {
      print('DatabaseService: Error inserting focus session - $e');
    }
  }

  Future<int> getTodayFocusTime() async {
    try {
      final db = await instance.database;
      final result = await db.rawQuery('''
        SELECT SUM(duration_seconds) as total
        FROM focus_sessions 
        WHERE date(start_time) = date('now', 'localtime')
      ''');
      if (result.isNotEmpty && result.first['total'] != null) {
        return result.first['total'] as int;
      }
      return 0;
    } catch (e) {
      print('DatabaseService: Error in getTodayFocusTime - $e');
      return 0;
    }
  }

  Future<int> getWeeklyFocusTime() async {
    try {
      final db = await instance.database;
      final result = await db.rawQuery('''
        SELECT SUM(duration_seconds) as total
        FROM focus_sessions 
        WHERE date(start_time) >= date('now', 'localtime', '-6 days')
      ''');
      if (result.isNotEmpty && result.first['total'] != null) {
        return result.first['total'] as int;
      }
      return 0;
    } catch (e) {
      print('DatabaseService: Error in getWeeklyFocusTime - $e');
      return 0;
    }
  }

  Future<int> getTasksCompletedToday() async {
    try {
      final db = await instance.database;
      final result = await db.rawQuery('''
        SELECT COUNT(id) as count
        FROM focus_sessions 
        WHERE date(start_time) = date('now', 'localtime')
      ''');
      if (result.isNotEmpty && result.first['count'] != null) {
        return result.first['count'] as int;
      }
      return 0;
    } catch (e) {
      print('DatabaseService: Error in getTasksCompletedToday - $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getWeeklyChartData() async {
    try {
      final db = await instance.database;
      final result = await db.rawQuery('''
        SELECT date(start_time) as session_date, SUM(duration_seconds) as total_seconds 
        FROM focus_sessions 
        WHERE date(start_time) >= date('now', 'localtime', '-6 days')
        GROUP BY date(start_time)
        ORDER BY session_date ASC
      ''');
      return result;
    } catch (e) {
      print('DatabaseService: Error in getWeeklyChartData - $e');
      return [];
    }
  }

  Future<Map<DateTime, int>> getMonthlyCalendarData() async {
    try {
      final db = await instance.database;
      final result = await db.rawQuery('''
        SELECT date(start_time) as session_date, SUM(duration_seconds) as total_seconds 
        FROM focus_sessions
        GROUP BY date(start_time)
      ''');
      
      final Map<DateTime, int> calendarData = {};
      for (var row in result) {
        if (row['session_date'] != null && row['total_seconds'] != null) {
          final dateString = row['session_date'] as String;
          final DateTime parsed = DateTime.parse(dateString);
          // Normalize to midnight to avoid time component issues with table_calendar
          final DateTime normalizedDate = DateTime.utc(parsed.year, parsed.month, parsed.day);
          calendarData[normalizedDate] = row['total_seconds'] as int;
        }
      }
      return calendarData;
    } catch (e) {
      print('DatabaseService: Error in getMonthlyCalendarData - $e');
      return {};
    }
  }
}
