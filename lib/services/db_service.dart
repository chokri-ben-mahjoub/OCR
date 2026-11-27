import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/scan_record.dart';

class DbService {
  DbService._();
  static final DbService instance = DbService._();

  Database? _db;

  Future<Database> get _database async {
    return _db ??= await openDatabase(
      p.join(await getDatabasesPath(), 'scans.db'),
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE scans(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          text TEXT NOT NULL,
          image_path TEXT,
          source TEXT,
          created_at INTEGER NOT NULL
        )'''),
    );
  }

  Future<List<ScanRecord>> all() async {
    final db = await _database;
    final rows = await db.query('scans', orderBy: 'created_at DESC');
    return rows.map(ScanRecord.fromMap).toList();
  }

  Future<int> insert(ScanRecord r) async {
    final db = await _database;
    return db.insert('scans', r.toMap()..remove('id'));
  }

  Future<void> update(ScanRecord r) async {
    final db = await _database;
    await db.update('scans', r.toMap(), where: 'id = ?', whereArgs: [r.id]);
  }

  Future<void> delete(int id) async {
    final db = await _database;
    await db.delete('scans', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clear() async {
    final db = await _database;
    await db.delete('scans');
  }
}
