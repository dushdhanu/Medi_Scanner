import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/dose_reminder.dart';
import '../models/medicine_analysis_result.dart';
import 'history_service.dart';

class DatabaseService {
  static const String _dbName = 'mediscan_vault.db';
  static const int _dbVersion = 4;
  static const String tableMedicines = 'medicines';
  static const String tableReminders = 'reminders';
  static const String tableDoseLogs = 'dose_logs';

  static Database? _database;

  /// Get the active SQLite database instance
  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initialize SQLite database and tables on the phone's internal storage
  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);

    final db = await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableMedicines (
            id TEXT PRIMARY KEY,
            brand_name_en TEXT,
            brand_name_si TEXT,
            generic_name_en TEXT,
            generic_name_si TEXT,
            dosage_strength TEXT,
            package_type TEXT,
            confidence_rating TEXT,
            image_path TEXT,
            expiry_date TEXT,
            batch_no TEXT,
            remaining_pills INTEGER,
            profile_id TEXT DEFAULT 'self',
            raw_json TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            is_favorite INTEGER DEFAULT 0,
            personal_notes TEXT
          )
        ''');

        // Create indexes for instant lightning-fast search by brand/generic names
        await db.execute('CREATE INDEX idx_medicines_brand ON $tableMedicines (brand_name_en, brand_name_si)');
        await db.execute('CREATE INDEX idx_medicines_created ON $tableMedicines (created_at DESC)');
        await db.execute('CREATE INDEX idx_medicines_profile ON $tableMedicines (profile_id)');

        await _createReminderTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          try {
            await db.execute('ALTER TABLE $tableMedicines ADD COLUMN expiry_date TEXT');
            await db.execute('ALTER TABLE $tableMedicines ADD COLUMN batch_no TEXT');
            await db.execute('ALTER TABLE $tableMedicines ADD COLUMN remaining_pills INTEGER');
          } catch (_) {}
        }
        if (oldVersion < 3) {
          try {
            await db.execute("ALTER TABLE $tableMedicines ADD COLUMN profile_id TEXT DEFAULT 'self'");
            await db.execute('CREATE INDEX IF NOT EXISTS idx_medicines_profile ON $tableMedicines (profile_id)');
          } catch (_) {}
        }
        if (oldVersion < 4) {
          try {
            await _createReminderTables(db);
          } catch (_) {}
        }
      },
    );

    // Auto-migrate any previously stored scans from SharedPreferences into SQLite
    await _migrateFromPreferences(db);

    return db;
  }

  /// Import existing SharedPreferences records into SQLite so user history is preserved
  static Future<void> _migrateFromPreferences(Database db) async {
    try {
      final oldItems = await HistoryService.getHistory();
      if (oldItems.isEmpty) return;

      final batch = db.batch();
      for (final item in oldItems) {
        batch.insert(
          tableMedicines,
          {
            'id': item.id,
            'brand_name_en': item.english.brandName,
            'brand_name_si': item.sinhala.brandName,
            'generic_name_en': item.english.genericName,
            'generic_name_si': item.sinhala.genericName,
            'dosage_strength': item.english.dosageStrength,
            'package_type': item.packageType,
            'confidence_rating': item.confidenceRating,
            'image_path': item.imagePath,
            'raw_json': item.toJsonString(),
            'created_at': item.timestamp.millisecondsSinceEpoch,
            'is_favorite': 0,
            'personal_notes': null,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      await batch.commit(noResult: true);
    } catch (_) {}
  }

  /// Insert or update a medicine scan record into the local SQLite database
  static Future<void> insertMedicine(
    MedicineAnalysisResult result, {
    String? notes,
    int? remainingPills,
    String? profileId,
  }) async {
    final db = await database;
    final assignedProfile = profileId ?? result.profileId;
    await db.insert(
      tableMedicines,
      {
        'id': result.id,
        'brand_name_en': result.english.brandName,
        'brand_name_si': result.sinhala.brandName,
        'generic_name_en': result.english.genericName,
        'generic_name_si': result.sinhala.genericName,
        'dosage_strength': result.english.dosageStrength,
        'package_type': result.packageType,
        'confidence_rating': result.confidenceRating,
        'image_path': result.imagePath,
        'expiry_date': result.expiryDate,
        'batch_no': result.batchNumber,
        'remaining_pills': remainingPills ?? result.remainingPills,
        'profile_id': assignedProfile,
        'raw_json': result.copyWith(profileId: assignedProfile).toJsonString(),
        'created_at': result.timestamp.millisecondsSinceEpoch,
        'is_favorite': 0,
        'personal_notes': notes,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    // Also sync with HistoryService for fallback
    await HistoryService.saveResult(result);
  }

  /// Update assigned family profile for a medicine
  static Future<void> updateMedicineProfile(String id, String profileId) async {
    final db = await database;
    final rows = await db.query(tableMedicines, where: 'id = ?', whereArgs: [id]);
    String? updatedRawJson;
    if (rows.isNotEmpty) {
      try {
        final decoded = jsonDecode(rows.first['raw_json'] as String) as Map<String, dynamic>;
        decoded['profileId'] = profileId;
        updatedRawJson = jsonEncode(decoded);
      } catch (_) {}
    }

    final updateData = <String, dynamic>{'profile_id': profileId};
    if (updatedRawJson != null) {
      updateData['raw_json'] = updatedRawJson;
    }

    await db.update(
      tableMedicines,
      updateData,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Update remaining pill count for inventory tracking
  static Future<void> updateRemainingPills(String id, int count) async {
    final db = await database;
    final rows = await db.query(tableMedicines, where: 'id = ?', whereArgs: [id]);
    String? updatedRawJson;
    if (rows.isNotEmpty) {
      try {
        final decoded = jsonDecode(rows.first['raw_json'] as String) as Map<String, dynamic>;
        decoded['remainingPills'] = count;
        updatedRawJson = jsonEncode(decoded);
      } catch (_) {}
    }

    final updateData = <String, dynamic>{'remaining_pills': count};
    if (updatedRawJson != null) {
      updateData['raw_json'] = updatedRawJson;
    }

    await db.update(
      tableMedicines,
      updateData,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Retrieve all saved medicines with optional search, favorite filter, and profile filter
  static Future<List<MedicineAnalysisResult>> getAllMedicines({
    String? searchQuery,
    bool onlyFavorites = false,
    String? profileId,
  }) async {
    final db = await database;
    String? where;
    List<dynamic>? whereArgs;

    final conditions = <String>[];
    final args = <dynamic>[];

    if (onlyFavorites) {
      conditions.add('is_favorite = 1');
    }

    if (profileId != null && profileId.isNotEmpty && profileId != 'all') {
      conditions.add('profile_id = ?');
      args.add(profileId);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = '%${searchQuery.trim().toLowerCase()}%';
      conditions.add(
        '(LOWER(brand_name_en) LIKE ? OR LOWER(brand_name_si) LIKE ? OR LOWER(generic_name_en) LIKE ? OR LOWER(generic_name_si) LIKE ?)',
      );
      args.addAll([query, query, query, query]);
    }

    if (conditions.isNotEmpty) {
      where = conditions.join(' AND ');
      whereArgs = args;
    }

    final List<Map<String, dynamic>> maps = await db.query(
      tableMedicines,
      where: where,
      whereArgs: whereArgs,
      orderBy: 'created_at DESC',
    );

    final results = <MedicineAnalysisResult>[];
    for (final row in maps) {
      try {
        final rawJson = row['raw_json'] as String;
        final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
        if (row['remaining_pills'] != null) {
          decoded['remainingPills'] = row['remaining_pills'];
        }
        if (row['profile_id'] != null) {
          decoded['profileId'] = row['profile_id'];
        }
        if (row['expiry_date'] != null && (decoded['expiryDate'] == null || decoded['expiryDate'].toString().isEmpty)) {
          decoded['expiryDate'] = row['expiry_date'];
        }
        if (row['batch_no'] != null && (decoded['batchNumber'] == null || decoded['batchNumber'].toString().isEmpty)) {
          decoded['batchNumber'] = row['batch_no'];
        }
        results.add(MedicineAnalysisResult.fromJson(decoded));
      } catch (_) {}
    }

    return results;
  }

  /// Toggle favorite status of a medicine record
  static Future<void> toggleFavorite(String id, bool isFavorite) async {
    final db = await database;
    await db.update(
      tableMedicines,
      {'is_favorite': isFavorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Check if a medicine is marked as favorite
  static Future<bool> isFavorite(String id) async {
    final db = await database;
    final res = await db.query(
      tableMedicines,
      columns: ['is_favorite'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (res.isNotEmpty) {
      return (res.first['is_favorite'] as int?) == 1;
    }
    return false;
  }

  /// Update personal patient notes for a medicine
  static Future<void> updateNotes(String id, String notes) async {
    final db = await database;
    await db.update(
      tableMedicines,
      {'personal_notes': notes},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete a single medicine record from the phone's database
  static Future<void> deleteMedicine(String id) async {
    final db = await database;
    await db.delete(
      tableMedicines,
      where: 'id = ?',
      whereArgs: [id],
    );
    await HistoryService.deleteResult(id);
  }

  /// Get total count of saved medicines in local storage
  static Future<int> getMedicineCount() async {
    final db = await database;
    final res = await db.rawQuery('SELECT COUNT(*) as count FROM $tableMedicines');
    return Sqflite.firstIntValue(res) ?? 0;
  }

  /// Clear all saved medicines from local phone database
  static Future<void> clearAll() async {
    final db = await database;
    await db.delete(tableMedicines);
    await HistoryService.clearHistory();
  }

  // ===========================================================================
  // DOSE REMINDERS & DAILY ADHERENCE TRACKING (v4)
  // ===========================================================================

  static Future<void> _createReminderTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableReminders (
        id TEXT PRIMARY KEY,
        medicine_name TEXT NOT NULL,
        medicine_id TEXT,
        profile_id TEXT DEFAULT 'self',
        time_slot TEXT NOT NULL,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,
        dosage_note TEXT,
        is_active INTEGER DEFAULT 1,
        notification_id INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_reminders_profile ON $tableReminders (profile_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_reminders_time ON $tableReminders (hour, minute)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableDoseLogs (
        id TEXT PRIMARY KEY,
        reminder_id TEXT NOT NULL,
        log_date TEXT NOT NULL,
        taken_at INTEGER NOT NULL,
        UNIQUE(reminder_id, log_date)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_dose_logs_date ON $tableDoseLogs (log_date)',
    );
  }

  /// Format a DateTime as YYYY-MM-DD for daily dose log keys
  static String formatLogDate([DateTime? date]) {
    final d = date ?? DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  /// Insert or update a scheduled dose reminder
  static Future<void> insertReminder(DoseReminder reminder) async {
    final db = await database;
    await db.insert(
      tableReminders,
      reminder.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Retrieve all reminders (optionally filtered by profileId or active status)
  static Future<List<DoseReminder>> getAllReminders({
    String? profileId,
    bool onlyActive = false,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <dynamic>[];

    if (onlyActive) {
      conditions.add('is_active = 1');
    }
    if (profileId != null && profileId.isNotEmpty && profileId != 'all') {
      conditions.add('profile_id = ?');
      args.add(profileId);
    }

    final rows = await db.query(
      tableReminders,
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'hour ASC, minute ASC, created_at DESC',
    );
    return rows.map(DoseReminder.fromMap).toList();
  }

  /// Pause or resume a scheduled reminder
  static Future<void> toggleReminderActive(String id, bool isActive) async {
    final db = await database;
    await db.update(
      tableReminders,
      {'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Permanently delete a reminder and its daily adherence logs
  static Future<void> deleteReminder(String id) async {
    final db = await database;
    await db.delete(tableDoseLogs, where: 'reminder_id = ?', whereArgs: [id]);
    await db.delete(tableReminders, where: 'id = ?', whereArgs: [id]);
  }

  /// Get all active reminders for today along with whether each dose was taken
  /// and the remaining pill count of any linked Vault medicine.
  static Future<List<TodayDoseItem>> getTodayDoses({
    String? profileId,
    DateTime? date,
  }) async {
    final db = await database;
    final activeReminders = await getAllReminders(
      profileId: profileId,
      onlyActive: true,
    );
    if (activeReminders.isEmpty) return [];

    final dateKey = formatLogDate(date);
    final logRows = await db.query(
      tableDoseLogs,
      where: 'log_date = ?',
      whereArgs: [dateKey],
    );

    final logByReminderId = <String, DateTime>{};
    for (final row in logRows) {
      final rid = row['reminder_id']?.toString();
      final ts = (row['taken_at'] as num?)?.toInt();
      if (rid != null && ts != null) {
        logByReminderId[rid] = DateTime.fromMillisecondsSinceEpoch(ts);
      }
    }

    // Build lookup of remaining pills by medicine id & normalized brand name
    final medRows = await db.query(
      tableMedicines,
      columns: ['id', 'brand_name_en', 'remaining_pills'],
    );
    final pillsById = <String, int?>{};
    final pillsByName = <String, int?>{};
    for (final m in medRows) {
      final id = m['id']?.toString();
      final brand = m['brand_name_en']?.toString().toLowerCase().trim();
      final pills = (m['remaining_pills'] as num?)?.toInt();
      if (id != null) pillsById[id] = pills;
      if (brand != null && brand.isNotEmpty) pillsByName[brand] = pills;
    }

    return activeReminders.map((reminder) {
      final takenAt = logByReminderId[reminder.id];
      int? linkedPills;
      if (reminder.medicineId != null &&
          pillsById.containsKey(reminder.medicineId)) {
        linkedPills = pillsById[reminder.medicineId];
      } else {
        linkedPills =
            pillsByName[reminder.medicineName.toLowerCase().trim()];
      }
      return TodayDoseItem(
        reminder: reminder,
        isTakenToday: takenAt != null,
        takenAt: takenAt,
        linkedRemainingPills: linkedPills,
      );
    }).toList();
  }

  /// Mark a dose as Taken or Untaken for the given date.
  /// Automatically decrements (or restores) remaining_pills in the Medicine Vault
  /// if linked to a saved medicine, and returns the updated pill count (if any).
  static Future<int?> setDoseTaken(
    DoseReminder reminder,
    bool taken, {
    DateTime? date,
  }) async {
    final db = await database;
    final dateKey = formatLogDate(date);
    final logId = '${reminder.id}_$dateKey';

    final existing = await db.query(
      tableDoseLogs,
      where: 'reminder_id = ? AND log_date = ?',
      whereArgs: [reminder.id, dateKey],
      limit: 1,
    );
    final wasTaken = existing.isNotEmpty;
    if (wasTaken == taken) {
      return null;
    }

    if (taken) {
      await db.insert(
        tableDoseLogs,
        {
          'id': logId,
          'reminder_id': reminder.id,
          'log_date': dateKey,
          'taken_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else {
      await db.delete(
        tableDoseLogs,
        where: 'reminder_id = ? AND log_date = ?',
        whereArgs: [reminder.id, dateKey],
      );
    }

    // Locate linked medicine (by medicineId first, fallback to brand name match)
    String? targetMedId = reminder.medicineId;
    int? currentPills;

    if (targetMedId != null && targetMedId.isNotEmpty) {
      final rows = await db.query(
        tableMedicines,
        columns: ['id', 'remaining_pills'],
        where: 'id = ?',
        whereArgs: [targetMedId],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        currentPills = (rows.first['remaining_pills'] as num?)?.toInt();
      } else {
        targetMedId = null;
      }
    }

    if (targetMedId == null) {
      final rows = await db.query(
        tableMedicines,
        columns: ['id', 'remaining_pills'],
        where: 'LOWER(brand_name_en) = ?',
        whereArgs: [reminder.medicineName.toLowerCase().trim()],
        orderBy: 'created_at DESC',
        limit: 1,
      );
      if (rows.isNotEmpty) {
        targetMedId = rows.first['id']?.toString();
        currentPills = (rows.first['remaining_pills'] as num?)?.toInt();
      }
    }

    if (targetMedId != null && currentPills != null) {
      final updatedCount = taken
          ? (currentPills > 0 ? currentPills - 1 : 0)
          : currentPills + 1;
      await updateRemainingPills(targetMedId, updatedCount);
      return updatedCount;
    }

    return null;
  }
}
