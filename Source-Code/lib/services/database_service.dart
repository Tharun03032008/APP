import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/persistence_models.dart';

/// Offline-first local persistence repository for monitoring sessions,
/// drowsiness events, and rest reminders.
/// Uses SQLite (`sqflite`) on Android and `SharedPreferences` JSON on Web.
/// Camera frames are never persisted.
class DatabaseService {
  static const _dbName = 'driver_drowsy.db';
  static const _dbVersion = 1;

  static const _webSessionsKey = 'dd_sessions_v1';
  static const _webEventsKey = 'dd_events_v1';
  static const _webRemindersKey = 'dd_reminders_v1';

  Database? _db;

  Future<Database?> _getDb() async {
    if (kIsWeb) return null;
    if (_db != null) return _db;

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    _db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE sessions (
            id TEXT PRIMARY KEY,
            started_at TEXT NOT NULL,
            ended_at TEXT,
            active_seconds INTEGER NOT NULL,
            interruption_count INTEGER NOT NULL,
            camera_failure_count INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE drowsiness_events (
            id TEXT PRIMARY KEY,
            session_id TEXT NOT NULL,
            timestamp TEXT NOT NULL,
            event_type TEXT NOT NULL,
            confidence REAL NOT NULL,
            score REAL NOT NULL,
            explanation TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE rest_reminders (
            id TEXT PRIMARY KEY,
            session_id TEXT NOT NULL,
            triggered_at TEXT NOT NULL,
            interval_minutes INTEGER NOT NULL,
            dismissed INTEGER NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Future schema migrations go here.
      },
    );
    return _db;
  }

  Future<void> saveSession(TripSessionRecord session) async {
    try {
      final db = await _getDb();
      if (db != null) {
        await db.insert(
          'sessions',
          session.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_webSessionsKey) ?? <String>[];
      list.removeWhere((e) => (jsonDecode(e) as Map)['id'] == session.id);
      list.insert(0, jsonEncode(session.toMap()));
      await prefs.setStringList(_webSessionsKey, list);
    } catch (e) {
      debugPrint('DatabaseService.saveSession error: $e');
    }
  }

  Future<List<TripSessionRecord>> getSessions() async {
    try {
      final db = await _getDb();
      if (db != null) {
        final rows = await db.query('sessions', orderBy: 'started_at DESC');
        return rows.map(TripSessionRecord.fromMap).toList();
      }

      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_webSessionsKey) ?? const <String>[];
      return list
          .map((e) => TripSessionRecord.fromMap(
                jsonDecode(e) as Map<String, dynamic>,
              ))
          .toList();
    } catch (e) {
      debugPrint('DatabaseService.getSessions error: $e');
      return const [];
    }
  }

  Future<void> saveDrowsinessEvent(PersistedDrowsinessEvent event) async {
    try {
      final db = await _getDb();
      if (db != null) {
        await db.insert(
          'drowsiness_events',
          event.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_webEventsKey) ?? <String>[];
      list.insert(0, jsonEncode(event.toMap()));
      await prefs.setStringList(_webEventsKey, list);
    } catch (e) {
      debugPrint('DatabaseService.saveDrowsinessEvent error: $e');
    }
  }

  Future<List<PersistedDrowsinessEvent>> getDrowsinessEvents() async {
    try {
      final db = await _getDb();
      if (db != null) {
        final rows =
            await db.query('drowsiness_events', orderBy: 'timestamp DESC');
        return rows.map(PersistedDrowsinessEvent.fromMap).toList();
      }

      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_webEventsKey) ?? const <String>[];
      return list
          .map((e) => PersistedDrowsinessEvent.fromMap(
                jsonDecode(e) as Map<String, dynamic>,
              ))
          .toList();
    } catch (e) {
      debugPrint('DatabaseService.getDrowsinessEvents error: $e');
      return const [];
    }
  }

  Future<void> saveRestReminder(RestReminderRecord reminder) async {
    try {
      final db = await _getDb();
      if (db != null) {
        await db.insert(
          'rest_reminders',
          reminder.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_webRemindersKey) ?? <String>[];
      list.insert(0, jsonEncode(reminder.toMap()));
      await prefs.setStringList(_webRemindersKey, list);
    } catch (e) {
      debugPrint('DatabaseService.saveRestReminder error: $e');
    }
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
