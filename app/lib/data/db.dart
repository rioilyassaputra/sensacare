import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../core/risk.dart';

class Screening {
  final String id; // anonymous UUID — the only identifier that ever leaves the device
  final DateTime at;
  final String patientName, gender, notes;
  final int ageMonths;
  final double celsius, koplik, score;
  final RiskLevel level;
  final double? lat, lng;
  final String? imagePath;
  final bool synced;

  Screening({
    required this.id,
    required this.at,
    required this.patientName,
    required this.gender,
    required this.ageMonths,
    required this.celsius,
    required this.koplik,
    required this.score,
    required this.level,
    this.notes = '',
    this.lat,
    this.lng,
    this.imagePath,
    this.synced = false,
  });

  Map<String, Object?> toRow() => {
        'id': id, 'at': at.millisecondsSinceEpoch, 'name': patientName, 'gender': gender,
        'age_months': ageMonths, 'celsius': celsius, 'koplik': koplik, 'score': score,
        'level': level.name, 'notes': notes, 'lat': lat, 'lng': lng, 'image': imagePath,
        'synced': synced ? 1 : 0, 'updated': DateTime.now().millisecondsSinceEpoch,
      };

  factory Screening.fromRow(Map<String, Object?> r) => Screening(
        id: r['id'] as String,
        at: DateTime.fromMillisecondsSinceEpoch(r['at'] as int),
        patientName: r['name'] as String,
        gender: r['gender'] as String,
        ageMonths: r['age_months'] as int,
        celsius: (r['celsius'] as num).toDouble(),
        koplik: (r['koplik'] as num).toDouble(),
        score: (r['score'] as num).toDouble(),
        level: RiskLevel.values.byName(r['level'] as String),
        notes: r['notes'] as String,
        lat: (r['lat'] as num?)?.toDouble(),
        lng: (r['lng'] as num?)?.toDouble(),
        imagePath: r['image'] as String?,
        synced: r['synced'] == 1,
      );

  /// Cloud payload: anonymised — no name, no image, coarse GPS (~1 km).
  Map<String, Object?> toCloud() => {
        'id': id, 'at': at.toUtc().toIso8601String(), 'gender': gender, 'age_months': ageMonths,
        'celsius': celsius, 'koplik': koplik, 'score': score, 'level': level.name,
        'lat': lat == null ? null : double.parse(lat!.toStringAsFixed(2)),
        'lng': lng == null ? null : double.parse(lng!.toStringAsFixed(2)),
      };
}

/// SQLCipher (AES-256) store. Opened only after PIN unlock.
class AppDb {
  static Database? _db;
  static Database get db => _db ?? (throw StateError('DB locked'));
  static bool get isOpen => _db != null;

  static Future<Directory> dir() => getApplicationDocumentsDirectory();
  static Future<String> _path() async => p.join((await dir()).path, 'sensacare.db');

  static Future<void> open(String key) async {
    await _db?.close();
    _db = null;
    _db = await openDatabase(await _path(), password: key, version: 1, onCreate: (d, _) async {
      await d.execute('''CREATE TABLE screenings(
        id TEXT PRIMARY KEY, at INTEGER NOT NULL, name TEXT NOT NULL, gender TEXT NOT NULL,
        age_months INTEGER NOT NULL CHECK(age_months >= 0), celsius REAL NOT NULL, koplik REAL NOT NULL,
        score REAL NOT NULL, level TEXT NOT NULL CHECK(level IN ('safe','warning','critical')),
        notes TEXT NOT NULL DEFAULT '', lat REAL, lng REAL, image TEXT,
        synced INTEGER NOT NULL DEFAULT 0, updated INTEGER NOT NULL)''');
      await d.execute('CREATE INDEX idx_at ON screenings(at)');
    });
    await _db!.rawQuery('SELECT count(*) FROM sqlite_master'); // forces key check
  }

  static Future<void> destroy() async {
    await _db?.close();
    _db = null;
    await deleteDatabase(await _path());
  }

  static Future<void> save(Screening s) =>
      db.insert('screenings', s.toRow(), conflictAlgorithm: ConflictAlgorithm.replace);

  static Future<void> delete(String id) => db.delete('screenings', where: 'id=?', whereArgs: [id]);

  static Future<List<Screening>> list({String q = ''}) async => (await db.query('screenings',
          where: q.isEmpty ? null : 'name LIKE ? OR notes LIKE ?',
          whereArgs: q.isEmpty ? null : ['%$q%', '%$q%'],
          orderBy: 'at DESC'))
      .map(Screening.fromRow)
      .toList();

  static Future<List<Screening>> unsynced() async =>
      (await db.query('screenings', where: 'synced=0', limit: 100)).map(Screening.fromRow).toList();

  static Future<void> markSynced(List<String> ids) => db.update('screenings', {'synced': 1},
      where: 'id IN (${List.filled(ids.length, '?').join(',')})', whereArgs: ids);

  /// Dashboard aggregates straight from SQLite.
  static Future<Map<String, int>> stats({DateTime? since}) async {
    final rows = await db.rawQuery(
        'SELECT level, synced, count(*) n FROM screenings WHERE at >= ? GROUP BY level, synced',
        [(since ?? DateTime(2000)).millisecondsSinceEpoch]);
    final m = <String, int>{'safe': 0, 'warning': 0, 'critical': 0, 'synced': 0, 'pending': 0};
    for (final r in rows) {
      final n = r['n'] as int;
      m[r['level'] as String] = m[r['level']]! + n;
      m[r['synced'] == 1 ? 'synced' : 'pending'] = m[r['synced'] == 1 ? 'synced' : 'pending']! + n;
    }
    return m;
  }

  /// Scans per day for the last [days] days (oldest first).
  static Future<List<(DateTime, int)>> daily(int days) async {
    final start = DateTime.now().subtract(Duration(days: days - 1));
    final from = DateTime(start.year, start.month, start.day);
    final rows = await db.query('screenings', columns: ['at'], where: 'at >= ?', whereArgs: [from.millisecondsSinceEpoch]);
    final counts = List.filled(days, 0);
    for (final r in rows) {
      final d = DateTime.fromMillisecondsSinceEpoch(r['at'] as int);
      final i = DateTime(d.year, d.month, d.day).difference(from).inDays;
      if (i >= 0 && i < days) counts[i]++;
    }
    return [for (var i = 0; i < days; i++) (from.add(Duration(days: i)), counts[i])];
  }
}
