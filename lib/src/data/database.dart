import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    if (kIsWeb) {
      throw UnsupportedError(
        'SQLite database is not supported on web. Repositories provide in-memory fallback.',
      );
    }
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'beam.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE habits (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            archived INTEGER NOT NULL DEFAULT 0,
            days_of_week TEXT,
            reminder_time TEXT
          );
        ''');

        await db.execute('''
          CREATE TABLE habit_entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            habit_id INTEGER NOT NULL,
            date TEXT NOT NULL,
            done INTEGER NOT NULL,
            UNIQUE(habit_id, date) ON CONFLICT REPLACE,
            FOREIGN KEY(habit_id) REFERENCES habits(id) ON DELETE CASCADE
          );
        ''');

        await db.execute('''
          CREATE TABLE mood_entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL UNIQUE,
            mood INTEGER NOT NULL,
            note TEXT
          );
        ''');

        await db.execute('''
          CREATE TABLE activities (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            archived INTEGER NOT NULL DEFAULT 0
          );
        ''');

        await db.execute('''
          CREATE TABLE activity_occurrences (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            activity_id INTEGER NOT NULL,
            timestamp TEXT NOT NULL,
            FOREIGN KEY(activity_id) REFERENCES activities(id) ON DELETE CASCADE
          );
        ''');
      },
    );
  }
}
