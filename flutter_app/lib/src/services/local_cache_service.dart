import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class LocalCacheService {
  LocalCacheService._();

  static final LocalCacheService instance = LocalCacheService._();

  static const _databaseName = 'patient_cache.db';
  static const _tableName = 'app_cache';
  static const _prefsPrefix = 'app_cache_';

  Database? _database;

  Future<void> saveJson(String key, Object? value) async {
    final encoded = jsonEncode(value);

    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefsPrefix$key', encoded);
      return;
    }

    final db = await _getDatabase();
    await db.insert(
      _tableName,
      <String, Object?>{
        'cache_key': key,
        'cache_value': encoded,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> readJsonMap(String key) async {
    final decoded = await _readDecoded(key);
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  Future<List<dynamic>?> readJsonList(String key) async {
    final decoded = await _readDecoded(key);
    return decoded is List<dynamic> ? decoded : null;
  }

  Future<void> clearAll() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final keys =
          prefs.getKeys().where((key) => key.startsWith(_prefsPrefix)).toList();
      for (final key in keys) {
        await prefs.remove(key);
      }
      return;
    }

    final db = await _getDatabase();
    await db.delete(_tableName);
  }

  Future<dynamic> _readDecoded(String key) async {
    String? encoded;

    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      encoded = prefs.getString('$_prefsPrefix$key');
    } else {
      final db = await _getDatabase();
      final rows = await db.query(
        _tableName,
        columns: const <String>['cache_value'],
        where: 'cache_key = ?',
        whereArgs: <Object?>[key],
        limit: 1,
      );

      if (rows.isNotEmpty) {
        encoded = rows.first['cache_value'] as String?;
      }
    }

    if (encoded == null || encoded.isEmpty) {
      return null;
    }

    return jsonDecode(encoded);
  }

  Future<Database> _getDatabase() async {
    final existingDatabase = _database;
    if (existingDatabase != null) {
      return existingDatabase;
    }

    final databasesPath = await getDatabasesPath();
    final path = p.join(databasesPath, _databaseName);

    final database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            cache_key TEXT PRIMARY KEY,
            cache_value TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
      },
    );

    _database = database;
    return database;
  }
}
