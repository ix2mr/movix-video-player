import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/entities/app_settings.dart';
import '../../domain/entities/video_folder.dart';

class MovixDatabase {
  static final MovixDatabase instance = MovixDatabase._();
  MovixDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, 'movix_player.db');
    _db = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE playback_history (
            video_path TEXT PRIMARY KEY,
            position_ms INTEGER NOT NULL,
            duration_ms INTEGER NOT NULL,
            last_watched_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE favorites (
            video_path TEXT PRIMARY KEY,
            added_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE watch_later (
            video_path TEXT PRIMARY KEY,
            added_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE playlists (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE playlist_items (
            playlist_id INTEGER NOT NULL,
            video_path TEXT NOT NULL,
            added_at INTEGER NOT NULL,
            PRIMARY KEY (playlist_id, video_path),
            FOREIGN KEY (playlist_id) REFERENCES playlists(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE network_streams (
            url TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            last_played_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  // --- Playback Progress & History ---
  Future<void> saveProgress({
    required String videoPath,
    required int positionMs,
    required int durationMs,
  }) async {
    final db = await database;
    await db.insert(
      'playback_history',
      {
        'video_path': videoPath,
        'position_ms': positionMs,
        'duration_ms': durationMs,
        'last_watched_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, PlaybackProgress>> getAllProgress() async {
    final db = await database;
    final rows = await db.query(
      'playback_history',
      orderBy: 'last_watched_at DESC',
    );
    final result = <String, PlaybackProgress>{};
    for (final row in rows) {
      final path = row['video_path'] as String;
      result[path] = PlaybackProgress(
        videoPath: path,
        positionMs: (row['position_ms'] as num).toInt(),
        durationMs: (row['duration_ms'] as num).toInt(),
        lastWatchedAt: DateTime.fromMillisecondsSinceEpoch(
          (row['last_watched_at'] as num).toInt(),
        ),
      );
    }
    return result;
  }

  Future<void> removeProgress(String videoPath) async {
    final db = await database;
    await db.delete(
      'playback_history',
      where: 'video_path = ?',
      whereArgs: [videoPath],
    );
  }

  Future<void> clearHistory() async {
    final db = await database;
    await db.delete('playback_history');
  }

  // --- Favorites ---
  Future<Set<String>> getFavorites() async {
    final db = await database;
    final rows = await db.query('favorites', orderBy: 'added_at DESC');
    return rows.map((r) => r['video_path'] as String).toSet();
  }

  Future<bool> toggleFavorite(String videoPath) async {
    final db = await database;
    final existing = await db.query(
      'favorites',
      where: 'video_path = ?',
      whereArgs: [videoPath],
    );
    if (existing.isNotEmpty) {
      await db.delete('favorites', where: 'video_path = ?', whereArgs: [videoPath]);
      return false;
    } else {
      await db.insert('favorites', {
        'video_path': videoPath,
        'added_at': DateTime.now().millisecondsSinceEpoch,
      });
      return true;
    }
  }

  // --- Watch Later ---
  Future<Set<String>> getWatchLater() async {
    final db = await database;
    final rows = await db.query('watch_later', orderBy: 'added_at DESC');
    return rows.map((r) => r['video_path'] as String).toSet();
  }

  Future<bool> toggleWatchLater(String videoPath) async {
    final db = await database;
    final existing = await db.query(
      'watch_later',
      where: 'video_path = ?',
      whereArgs: [videoPath],
    );
    if (existing.isNotEmpty) {
      await db.delete('watch_later', where: 'video_path = ?', whereArgs: [videoPath]);
      return false;
    } else {
      await db.insert('watch_later', {
        'video_path': videoPath,
        'added_at': DateTime.now().millisecondsSinceEpoch,
      });
      return true;
    }
  }

  // --- Playlists ---
  Future<List<MovixPlaylist>> getPlaylists() async {
    final db = await database;
    final rows = await db.query('playlists', orderBy: 'created_at DESC');
    final result = <MovixPlaylist>[];
    for (final row in rows) {
      final id = (row['id'] as num).toInt();
      final itemRows = await db.query(
        'playlist_items',
        where: 'playlist_id = ?',
        whereArgs: [id],
        orderBy: 'added_at ASC',
      );
      result.add(
        MovixPlaylist(
          id: id,
          name: row['name'] as String,
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            (row['created_at'] as num).toInt(),
          ),
          videoPaths: itemRows.map((e) => e['video_path'] as String).toList(),
        ),
      );
    }
    return result;
  }

  Future<int> createPlaylist(String name) async {
    final db = await database;
    return db.insert('playlists', {
      'name': name.trim(),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> renamePlaylist(int id, String newName) async {
    final db = await database;
    await db.update(
      'playlists',
      {'name': newName.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deletePlaylist(int id) async {
    final db = await database;
    await db.delete('playlist_items', where: 'playlist_id = ?', whereArgs: [id]);
    await db.delete('playlists', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> addVideoToPlaylist(int playlistId, String videoPath) async {
    final db = await database;
    await db.insert(
      'playlist_items',
      {
        'playlist_id': playlistId,
        'video_path': videoPath,
        'added_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> removeVideoFromPlaylist(int playlistId, String videoPath) async {
    final db = await database;
    await db.delete(
      'playlist_items',
      where: 'playlist_id = ? AND video_path = ?',
      whereArgs: [playlistId, videoPath],
    );
  }

  // --- Network Streams ---
  Future<void> saveNetworkStream(String url, String title) async {
    final db = await database;
    await db.insert(
      'network_streams',
      {
        'url': url,
        'title': title,
        'last_played_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getNetworkStreams() async {
    final db = await database;
    return db.query('network_streams', orderBy: 'last_played_at DESC', limit: 20);
  }

  Future<void> deleteNetworkStream(String url) async {
    final db = await database;
    await db.delete('network_streams', where: 'url = ?', whereArgs: [url]);
  }

  // --- Settings ---
  Future<void> saveSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<AppSettings> loadSettings() async {
    final db = await database;
    final rows = await db.query('settings');
    final map = <String, String>{
      for (final row in rows) row['key'] as String: row['value'] as String,
    };

    final aspectIdx = int.tryParse(map['defaultAspectRatio'] ?? '') ?? 0;
    final safeAspect = AspectRatioMode.values[
        aspectIdx.clamp(0, AspectRatioMode.values.length - 1)];

    final rotIdx = int.tryParse(map['defaultRotationMode'] ?? '') ?? 0;
    final safeRotation =
        RotationMode.values[rotIdx.clamp(0, RotationMode.values.length - 1)];

    return AppSettings(
      localeCode: map['localeCode'] ?? 'ar',
      hardwareAcceleration: map['hardwareAcceleration'] != '0',
      backgroundPlayback: map['backgroundPlayback'] != '0',
      cinemaModeDefault: map['cinemaModeDefault'] == '1',
      pauseOnHeadsetDisconnect: map['pauseOnHeadsetDisconnect'] != '0',
      defaultAspectRatio: safeAspect,
      defaultRotationMode: safeRotation,
      subtitleSettings: SubtitleSettings(
        fontSize: double.tryParse(map['sub_fontSize'] ?? '') ?? 22.0,
        textColorValue: int.tryParse(map['sub_color'] ?? '') ?? 0xFFFFFFFF,
        backgroundOpacity: double.tryParse(map['sub_bgOpacity'] ?? '') ?? 0.55,
        delaySeconds: double.tryParse(map['sub_delay'] ?? '') ?? 0.0,
        bold: map['sub_bold'] == '1',
      ),
    );
  }

  Future<void> saveAllSettings(AppSettings s) async {
    await saveSetting('localeCode', s.localeCode);
    await saveSetting('hardwareAcceleration', s.hardwareAcceleration ? '1' : '0');
    await saveSetting('backgroundPlayback', s.backgroundPlayback ? '1' : '0');
    await saveSetting('cinemaModeDefault', s.cinemaModeDefault ? '1' : '0');
    await saveSetting(
        'pauseOnHeadsetDisconnect', s.pauseOnHeadsetDisconnect ? '1' : '0');
    await saveSetting('defaultAspectRatio', s.defaultAspectRatio.index.toString());
    await saveSetting('defaultRotationMode', s.defaultRotationMode.index.toString());
    await saveSetting('sub_fontSize', s.subtitleSettings.fontSize.toString());
    await saveSetting('sub_color', s.subtitleSettings.textColorValue.toString());
    await saveSetting(
        'sub_bgOpacity', s.subtitleSettings.backgroundOpacity.toString());
    await saveSetting('sub_delay', s.subtitleSettings.delaySeconds.toString());
    await saveSetting('sub_bold', s.subtitleSettings.bold ? '1' : '0');
  }
}
