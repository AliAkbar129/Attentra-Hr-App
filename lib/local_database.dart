import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class LocalDatabase {
  static final LocalDatabase instance = LocalDatabase._init();
  static Database? _database;

  LocalDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('attendance_vault.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Stores offline check-ins waiting to be verified by the server
    await db.execute('''
      CREATE TABLE offline_attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_code TEXT NOT NULL,
        username TEXT NOT NULL,
        latitude TEXT NOT NULL,
        longitude TEXT NOT NULL,
        image_path TEXT NOT NULL,
        status TEXT NOT NULL,
        exact_timestamp TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Stores continuous GPS pings to sync to Firebase later
    await db.execute('''
      CREATE TABLE location_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        employee_code TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        timestamp TEXT NOT NULL,
        event_type TEXT NOT NULL, 
        is_synced INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<int> insertOfflineAttendance(Map<String, dynamic> data) async {
    final db = await instance.database;
    return await db.insert('offline_attendance', data);
  }

  Future<List<Map<String, dynamic>>> getUnsyncedAttendance() async {
    final db = await instance.database;
    return await db.query(
      'offline_attendance',
      where: 'is_synced = ?',
      whereArgs: [0],
      orderBy: 'id ASC',
    );
  }

  Future<void> markAttendanceAsSynced(int id) async {
    final db = await instance.database;
    await db.update(
      'offline_attendance',
      {'is_synced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ✅ NEW: Completely obliterates the offline record so it never loops
  Future<void> deleteOfflineAttendance(int id) async {
    final db = await instance.database;
    await db.delete(
      'offline_attendance',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
