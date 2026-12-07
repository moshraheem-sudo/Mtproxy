import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/proxy_entity.dart';

/// Local SQLite database for storing MTProto proxies.
/// Uses the same `proxies` table schema as the original Room `AppDatabase`.
class ProxyDatabase {
  static const String _dbName = 'teleproxy.db';
  static const String tableProxies = 'proxies';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS $tableProxies (
            id TEXT PRIMARY KEY,
            server TEXT NOT NULL,
            port INTEGER NOT NULL,
            secret TEXT NOT NULL,
            latencyMs INTEGER NOT NULL DEFAULT -1,
            isReachable INTEGER NOT NULL DEFAULT 0,
            isFavorite INTEGER NOT NULL DEFAULT 0,
            secretType TEXT NOT NULL DEFAULT 'MTProto',
            lastCheckedAt INTEGER NOT NULL DEFAULT 0,
            addedAt INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
    );
    return _db!;
  }

  Future<List<ProxyEntity>> getAllProxies() async {
    final db = await database;
    final rows = await db.query(
      tableProxies,
      orderBy: 'isFavorite DESC, isReachable DESC, latencyMs ASC, addedAt DESC',
    );
    return rows.map(ProxyEntity.fromMap).toList();
  }

  Future<void> upsertProxies(List<ProxyEntity> proxies) async {
    if (proxies.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final proxy in proxies) {
      batch.insert(
        tableProxies,
        proxy.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> updateProxy(ProxyEntity proxy) async {
    final db = await database;
    await db.update(
      tableProxies,
      proxy.toMap(),
      where: 'id = ?',
      whereArgs: [proxy.id],
    );
  }

  Future<void> setFavorite(String id, bool isFavorite) async {
    final db = await database;
    await db.update(
      tableProxies,
      {'isFavorite': isFavorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteProxy(String id) async {
    final db = await database;
    await db.delete(
      tableProxies,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAll() async {
    final db = await database;
    await db.delete(tableProxies);
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
