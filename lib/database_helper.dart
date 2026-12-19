import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'database_factory_stub.dart'
    if (dart.library.js_interop) 'database_factory_web.dart';

// LOGIC: all database access for the study planner lives in this file
class DatabaseHelper {
  DatabaseHelper._();

  // LOGIC: single shared instance used by the whole app
  static final DatabaseHelper instance = DatabaseHelper._();

  // LOGIC: keep the open database so it is opened only once
  Database? _database;

  Future<Database> get database async {
    return _database ?? await initDatabase();
  }

  // LOGIC: open (or create) goals.db and create the goals table
  Future<Database> initDatabase() async {
    if (_database != null) {
      return _database!;
    }
    // LOGIC: on web, sqflite needs the ffi web factory to be selected first
    DatabaseFactory? webFactory = getWebDatabaseFactory();
    if (webFactory != null) {
      databaseFactory = webFactory;
    }
    String dbPath = join(await getDatabasesPath(), 'goals.db');
    _database = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE goals(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            subject TEXT,
            hours INTEGER,
            done INTEGER
          )
        ''');
      },
    );
    return _database!;
  }

  // LOGIC: save one goal (bool done is stored as 1 or 0) and return its new id
  Future<int> insertGoal(Map<String, dynamic> goal) async {
    Database db = await database;
    return db.insert('goals', {
      'subject': goal['subject'],
      'hours': goal['hours'],
      'done': goal['done'] == true ? 1 : 0,
    });
  }

  // LOGIC: read all goals and convert done back from int to bool
  Future<List<Map<String, dynamic>>> getGoals() async {
    Database db = await database;
    List<Map<String, Object?>> rows = await db.query('goals', orderBy: 'id ASC');
    return rows.map((row) {
      return {
        'id': row['id'],
        'subject': row['subject'],
        'hours': row['hours'],
        'done': row['done'] == 1,
      };
    }).toList();
  }

  // LOGIC: change the done value of one goal by its id
  Future<void> updateGoal(int id, bool done) async {
    Database db = await database;
    await db.update(
      'goals',
      {'done': done ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // LOGIC: remove one goal by its id
  Future<void> deleteGoal(int id) async {
    Database db = await database;
    await db.delete('goals', where: 'id = ?', whereArgs: [id]);
  }

  // LOGIC: close the database (used when the app restarts or in tests)
  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
