import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  static String? _customPath;

  // Demo account identifiers & credentials
  static const String demoFarmerId = 'demo-farmer-001';
  static const String demoFarmerEmail = 'farmer@aqua.com';
  static const String demoFarmerPassword = 'password123';
  static const String demoFarmerName = 'Kwame Mensah';

  static const String demoVetId = 'demo-vet-001';
  static const String demoVetEmail = 'vet@aqua.com';
  static const String demoVetPassword = 'password123';
  static const String demoVetName = 'Dr. Amara Okafor';

  static const int _schemaVersion = 3;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) return _database!;
    _database = await _initDB(_customPath ?? 'fish_farming.db');
    return _database!;
  }

  /// Normalizes Dart maps for SQLite by converting booleans to integers (1/0).
  static Map<String, dynamic> toSqliteRow(Map<String, dynamic> map) {
    final result = <String, dynamic>{};
    map.forEach((key, value) {
      if (value is bool) {
        result[key] = value ? 1 : 0;
      } else {
        result[key] = value;
      }
    });
    return result;
  }

  /// Resets the singleton database handle for isolated unit tests.
  static Future<void> resetForTesting({String? path}) async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = null;
    _customPath = path;
  }

  Future<Database> _initDB(String filePath) async {
    final String path;
    if (filePath == inMemoryDatabasePath || isAbsolute(filePath)) {
      path = filePath;
    } else {
      final dbPath = await getDatabasesPath();
      path = join(dbPath, filePath);
    }

    return openDatabase(
      path,
      version: _schemaVersion,
      onUpgrade: (db, oldVersion, newVersion) async {
        await _dropAllTables(db);
        await _createDB(db, newVersion);
      },
      onCreate: _createDB,
    );
  }

  Future<void> _dropAllTables(Database db) async {
    final tables = [
      'disease_symptoms',
      'symptoms',
      'diseases',
      'water_quality_readings',
      'maintenance_logs',
      'feeding_schedules',
      'fish_stocks',
      'ponds',
      'chat_messages',
      'announcements',
      'sync_queue',
      'users',
    ];
    for (final table in tables) {
      await db.execute('DROP TABLE IF EXISTS $table');
    }
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        phone_number TEXT,
        role TEXT NOT NULL DEFAULT 'FARMER',
        active INTEGER NOT NULL DEFAULT 1,
        setup_complete INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE ponds (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        size REAL NOT NULL,
        depth REAL NOT NULL,
        location TEXT NOT NULL,
        type TEXT NOT NULL,
        active INTEGER NOT NULL DEFAULT 1,
        farmer_id TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE fish_stocks (
        id TEXT PRIMARY KEY,
        species TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        average_weight REAL NOT NULL,
        source TEXT NOT NULL,
        cost_per_unit REAL NOT NULL,
        date_added TEXT NOT NULL,
        active INTEGER NOT NULL DEFAULT 1,
        pond_id TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE feeding_schedules (
        id TEXT PRIMARY KEY,
        feed_type TEXT NOT NULL,
        schedule_time TEXT NOT NULL,
        quantity REAL NOT NULL,
        frequency TEXT NOT NULL,
        notes TEXT,
        active INTEGER NOT NULL DEFAULT 1,
        pond_id TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE water_quality_readings (
        id TEXT PRIMARY KEY,
        pond_id TEXT NOT NULL,
        ph REAL NOT NULL,
        temperature REAL NOT NULL,
        dissolved_oxygen REAL NOT NULL,
        ammonia REAL,
        recorded_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE maintenance_logs (
        id TEXT PRIMARY KEY,
        pond_id TEXT NOT NULL,
        farmer_id TEXT NOT NULL,
        task_name TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'Water Quality',
        description TEXT,
        status TEXT NOT NULL DEFAULT 'Pending',
        log_date TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE diseases (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        treatment TEXT,
        prevention TEXT,
        image_url TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE symptoms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE
      )
    ''');

    await db.execute('''
      CREATE TABLE disease_symptoms (
        disease_id INTEGER NOT NULL,
        symptom_id INTEGER NOT NULL,
        PRIMARY KEY (disease_id, symptom_id),
        FOREIGN KEY (disease_id) REFERENCES diseases (id),
        FOREIGN KEY (symptom_id) REFERENCES symptoms (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE chat_messages (
        id TEXT PRIMARY KEY,
        sender_id TEXT NOT NULL,
        receiver_id TEXT,
        content TEXT,
        image_url TEXT,
        message_type TEXT NOT NULL DEFAULT 'text',
        timestamp TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE announcements (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        severity TEXT NOT NULL DEFAULT 'medium',
        created_by TEXT,
        creator_name TEXT,
        active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        table_name TEXT NOT NULL,
        operation TEXT NOT NULL,
        data TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await _seedDemoData(db);
  }

  /// Clears all tables and re-seeds the full set of SQLite demo data.
  Future<void> resetDemoData() async {
    final db = await database;
    await db.transaction((txn) async {
      final tables = [
        'disease_symptoms',
        'symptoms',
        'diseases',
        'water_quality_readings',
        'maintenance_logs',
        'feeding_schedules',
        'fish_stocks',
        'ponds',
        'chat_messages',
        'announcements',
        'sync_queue',
        'users',
      ];
      for (final table in tables) {
        await txn.delete(table);
      }
    });
    await _seedDemoData(db);
  }

  Future<void> _seedDemoData(Database db) async {
    await _seedUsers(db);
    await _seedPonds(db);
    await _seedFishStocks(db);
    await _seedFeedingSchedules(db);
    await _seedWaterQualityReadings(db);
    await _seedMaintenanceLogs(db);
    await _seedChatMessages(db);
    await _seedAnnouncements(db);
    await _seedDiseases(db);
  }

  Future<void> _seedUsers(Database db) async {
    final now = DateTime.now();
    final users = [
      {
        'id': demoFarmerId,
        'full_name': demoFarmerName,
        'email': demoFarmerEmail,
        'password': demoFarmerPassword,
        'phone_number': '+233 24 555 0142',
        'role': 'FARMER',
        'active': 1,
        'setup_complete': 1,
        'created_at': now.subtract(const Duration(days: 60)).toIso8601String(),
      },
      {
        'id': demoVetId,
        'full_name': demoVetName,
        'email': demoVetEmail,
        'password': demoVetPassword,
        'phone_number': '+233 20 555 0198',
        'role': 'VET',
        'active': 1,
        'setup_complete': 1,
        'created_at': now.subtract(const Duration(days: 90)).toIso8601String(),
      },
    ];

    for (final user in users) {
      await db.insert('users', user, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _seedPonds(Database db) async {
    final now = DateTime.now();
    final ponds = [
      {
        'id': 'pond-demo-1',
        'name': 'North Tilapia Pond A',
        'size': 450.0,
        'depth': 1.5,
        'location': 'North Sector A',
        'type': 'earthen',
        'active': 1,
        'farmer_id': demoFarmerId,
        'created_at': now.subtract(const Duration(days: 45)).toIso8601String(),
      },
      {
        'id': 'pond-demo-2',
        'name': 'Catfish Raceway B',
        'size': 180.0,
        'depth': 1.3,
        'location': 'East Hatchery Wing',
        'type': 'concrete',
        'active': 1,
        'farmer_id': demoFarmerId,
        'created_at': now.subtract(const Duration(days: 35)).toIso8601String(),
      },
      {
        'id': 'pond-demo-3',
        'name': 'Fingerling Nursery Tank C',
        'size': 65.0,
        'depth': 1.1,
        'location': 'Indoor RAS Unit',
        'type': 'tank',
        'active': 1,
        'farmer_id': demoFarmerId,
        'created_at': now.subtract(const Duration(days: 22)).toIso8601String(),
      },
      {
        'id': 'pond-demo-4',
        'name': 'Grow-Out Lined Pond D',
        'size': 320.0,
        'depth': 1.6,
        'location': 'South Terrace',
        'type': 'lined',
        'active': 1,
        'farmer_id': demoFarmerId,
        'created_at': now.subtract(const Duration(days: 14)).toIso8601String(),
      },
    ];

    for (final pond in ponds) {
      await db.insert('ponds', pond, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _seedFishStocks(Database db) async {
    final now = DateTime.now();
    final stocks = [
      {
        'id': 'stock-demo-1',
        'species': 'Nile Tilapia',
        'quantity': 2400,
        'average_weight': 0.38,
        'source': 'Volta Aquaculture Hatchery',
        'cost_per_unit': 0.18,
        'date_added': now.subtract(const Duration(days: 42)).toIso8601String(),
        'active': 1,
        'pond_id': 'pond-demo-1',
      },
      {
        'id': 'stock-demo-2',
        'species': 'African Catfish (Clarias)',
        'quantity': 1600,
        'average_weight': 0.55,
        'source': 'Premier Fingerlings Ltd',
        'cost_per_unit': 0.24,
        'date_added': now.subtract(const Duration(days: 33)).toIso8601String(),
        'active': 1,
        'pond_id': 'pond-demo-2',
      },
      {
        'id': 'stock-demo-3',
        'species': 'Tilapia Fingerlings',
        'quantity': 4200,
        'average_weight': 0.04,
        'source': 'National Seed Center',
        'cost_per_unit': 0.06,
        'date_added': now.subtract(const Duration(days: 18)).toIso8601String(),
        'active': 1,
        'pond_id': 'pond-demo-3',
      },
      {
        'id': 'stock-demo-4',
        'species': 'Hybrid Catfish',
        'quantity': 1250,
        'average_weight': 0.48,
        'source': 'Delta Fish Genetics',
        'cost_per_unit': 0.22,
        'date_added': now.subtract(const Duration(days: 12)).toIso8601String(),
        'active': 1,
        'pond_id': 'pond-demo-4',
      },
      {
        'id': 'stock-demo-5',
        'species': 'Silver Carp (Polyculture)',
        'quantity': 300,
        'average_weight': 0.65,
        'source': 'Volta Aquaculture Hatchery',
        'cost_per_unit': 0.30,
        'date_added': now.subtract(const Duration(days: 28)).toIso8601String(),
        'active': 1,
        'pond_id': 'pond-demo-1',
      },
    ];

    for (final stock in stocks) {
      await db.insert('fish_stocks', stock, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _seedFeedingSchedules(Database db) async {
    final schedules = [
      {
        'id': 'sched-demo-1',
        'feed_type': '3mm Floating Tilapia Pellets',
        'schedule_time': '07:30',
        'quantity': 12.0,
        'frequency': 'Daily',
        'notes': 'Broadcast across north leeward side.',
        'active': 1,
        'pond_id': 'pond-demo-1',
      },
      {
        'id': 'sched-demo-2',
        'feed_type': '3mm Floating Tilapia Pellets',
        'schedule_time': '16:00',
        'quantity': 10.0,
        'frequency': 'Daily',
        'notes': 'Monitor feeding response after 15 mins.',
        'active': 1,
        'pond_id': 'pond-demo-1',
      },
      {
        'id': 'sched-demo-3',
        'feed_type': '4.5mm High-Protein Catfish Pellets',
        'schedule_time': '08:00',
        'quantity': 14.5,
        'frequency': 'Twice Daily',
        'notes': 'Check aerator output before feeding.',
        'active': 1,
        'pond_id': 'pond-demo-2',
      },
      {
        'id': 'sched-demo-4',
        'feed_type': '1.5mm Starter Crumble',
        'schedule_time': '09:00',
        'quantity': 4.0,
        'frequency': 'Daily',
        'notes': 'Split into small portions for nursery fry.',
        'active': 1,
        'pond_id': 'pond-demo-3',
      },
      {
        'id': 'sched-demo-5',
        'feed_type': '4.5mm High-Protein Catfish Pellets',
        'schedule_time': '17:00',
        'quantity': 8.5,
        'frequency': 'Daily',
        'notes': 'Evening ration for grow-out pond.',
        'active': 1,
        'pond_id': 'pond-demo-4',
      },
    ];

    for (final sched in schedules) {
      await db.insert('feeding_schedules', sched, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _seedWaterQualityReadings(Database db) async {
    final now = DateTime.now();
    final readings = [
      // Pond 1 — Healthy
      {
        'id': 'wq-demo-1',
        'pond_id': 'pond-demo-1',
        'ph': 7.2,
        'temperature': 26.8,
        'dissolved_oxygen': 6.9,
        'ammonia': 0.03,
        'recorded_at': now.subtract(const Duration(days: 5)).toIso8601String(),
      },
      {
        'id': 'wq-demo-2',
        'pond_id': 'pond-demo-1',
        'ph': 7.3,
        'temperature': 27.1,
        'dissolved_oxygen': 6.6,
        'ammonia': 0.04,
        'recorded_at': now.subtract(const Duration(days: 2)).toIso8601String(),
      },
      {
        'id': 'wq-demo-3',
        'pond_id': 'pond-demo-1',
        'ph': 7.1,
        'temperature': 26.5,
        'dissolved_oxygen': 7.2,
        'ammonia': 0.02,
        'recorded_at': now.subtract(const Duration(hours: 6)).toIso8601String(),
      },
      // Pond 2 — Slightly warm & lower DO (triggers ATTENTION badge)
      {
        'id': 'wq-demo-4',
        'pond_id': 'pond-demo-2',
        'ph': 6.8,
        'temperature': 29.4,
        'dissolved_oxygen': 5.6,
        'ammonia': 0.08,
        'recorded_at': now.subtract(const Duration(days: 4)).toIso8601String(),
      },
      {
        'id': 'wq-demo-5',
        'pond_id': 'pond-demo-2',
        'ph': 6.6,
        'temperature': 30.8,
        'dissolved_oxygen': 5.1,
        'ammonia': 0.11,
        'recorded_at': now.subtract(const Duration(days: 1)).toIso8601String(),
      },
      {
        'id': 'wq-demo-6',
        'pond_id': 'pond-demo-2',
        'ph': 6.4,
        'temperature': 32.4,
        'dissolved_oxygen': 4.7,
        'ammonia': 0.14,
        'recorded_at': now.subtract(const Duration(hours: 3)).toIso8601String(),
      },
      // Pond 3 — Nursery RAS (Healthy)
      {
        'id': 'wq-demo-7',
        'pond_id': 'pond-demo-3',
        'ph': 7.4,
        'temperature': 26.1,
        'dissolved_oxygen': 7.3,
        'ammonia': 0.02,
        'recorded_at': now.subtract(const Duration(days: 3)).toIso8601String(),
      },
      {
        'id': 'wq-demo-8',
        'pond_id': 'pond-demo-3',
        'ph': 7.5,
        'temperature': 26.3,
        'dissolved_oxygen': 7.1,
        'ammonia': 0.03,
        'recorded_at': now.subtract(const Duration(days: 1)).toIso8601String(),
      },
      {
        'id': 'wq-demo-9',
        'pond_id': 'pond-demo-3',
        'ph': 7.4,
        'temperature': 26.0,
        'dissolved_oxygen': 7.4,
        'ammonia': 0.02,
        'recorded_at': now.subtract(const Duration(hours: 4)).toIso8601String(),
      },
      // Pond 4 — Grow-Out Lined (Healthy)
      {
        'id': 'wq-demo-10',
        'pond_id': 'pond-demo-4',
        'ph': 7.0,
        'temperature': 27.6,
        'dissolved_oxygen': 6.4,
        'ammonia': 0.05,
        'recorded_at': now.subtract(const Duration(days: 6)).toIso8601String(),
      },
      {
        'id': 'wq-demo-11',
        'pond_id': 'pond-demo-4',
        'ph': 7.1,
        'temperature': 28.2,
        'dissolved_oxygen': 6.1,
        'ammonia': 0.06,
        'recorded_at': now.subtract(const Duration(days: 2)).toIso8601String(),
      },
      {
        'id': 'wq-demo-12',
        'pond_id': 'pond-demo-4',
        'ph': 7.2,
        'temperature': 27.8,
        'dissolved_oxygen': 6.5,
        'ammonia': 0.04,
        'recorded_at': now.subtract(const Duration(hours: 5)).toIso8601String(),
      },
    ];

    for (final reading in readings) {
      await db.insert('water_quality_readings', reading, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _seedMaintenanceLogs(Database db) async {
    final now = DateTime.now();
    final logs = [
      {
        'id': 'maint-demo-1',
        'pond_id': 'pond-demo-1',
        'farmer_id': demoFarmerId,
        'task_name': 'Inspect paddlewheel aerators',
        'category': 'Equipment',
        'description': 'Checked bearings, drive belts, and splash pattern.',
        'status': 'Completed',
        'log_date': now.subtract(const Duration(days: 1)).toIso8601String(),
      },
      {
        'id': 'maint-demo-2',
        'pond_id': 'pond-demo-2',
        'farmer_id': demoFarmerId,
        'task_name': '25% partial water exchange',
        'category': 'Water Quality',
        'description': 'Lower afternoon temperature and dilute ammonia in Raceway B.',
        'status': 'In Progress',
        'log_date': now.subtract(const Duration(hours: 4)).toIso8601String(),
      },
      {
        'id': 'maint-demo-3',
        'pond_id': 'pond-demo-3',
        'farmer_id': demoFarmerId,
        'task_name': 'Clean bio-filter & outlet screen',
        'category': 'Filter & Drainage',
        'description': 'Rinse sponge media with pond water to preserve nitrifying bacteria.',
        'status': 'Pending',
        'log_date': now.subtract(const Duration(hours: 2)).toIso8601String(),
      },
      {
        'id': 'maint-demo-4',
        'pond_id': 'pond-demo-4',
        'farmer_id': demoFarmerId,
        'task_name': 'Calibrate digital pH & DO meter',
        'category': 'Water Quality',
        'description': 'Verify probe accuracy using pH 7.0 and 4.0 buffer solutions.',
        'status': 'Pending',
        'log_date': now.toIso8601String(),
      },
      {
        'id': 'maint-demo-5',
        'pond_id': 'pond-demo-1',
        'farmer_id': demoFarmerId,
        'task_name': 'Harvest sampling & weight check',
        'category': 'Stock Health',
        'description': 'Weigh 50 random tilapia to update FCR projections.',
        'status': 'Completed',
        'log_date': now.subtract(const Duration(days: 2)).toIso8601String(),
      },
    ];

    for (final log in logs) {
      await db.insert('maintenance_logs', log, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _seedChatMessages(Database db) async {
    final now = DateTime.now();
    final messages = [
      {
        'id': 'msg-demo-1',
        'sender_id': demoVetId,
        'receiver_id': demoFarmerId,
        'content':
            'Good morning Kwame! I reviewed your latest readings — North Tilapia Pond A and Nursery Tank C look great.',
        'image_url': null,
        'message_type': 'text',
        'timestamp': now.subtract(const Duration(hours: 5)).toIso8601String(),
      },
      {
        'id': 'msg-demo-2',
        'sender_id': demoFarmerId,
        'receiver_id': demoVetId,
        'content':
            'Thanks Dr. Okafor! Catfish Raceway B reached 32.4°C with dissolved oxygen at 4.7 mg/L this afternoon.',
        'image_url': null,
        'message_type': 'text',
        'timestamp': now.subtract(const Duration(hours: 3)).toIso8601String(),
      },
      {
        'id': 'msg-demo-3',
        'sender_id': demoVetId,
        'receiver_id': demoFarmerId,
        'content':
            'Please start a 25% partial water exchange, run supplemental aeration overnight, and hold evening feed down by 20% until DO rises above 5.5 mg/L.',
        'image_url': null,
        'message_type': 'text',
        'timestamp': now.subtract(const Duration(hours: 2, minutes: 30)).toIso8601String(),
      },
      {
        'id': 'msg-demo-4',
        'sender_id': demoFarmerId,
        'receiver_id': demoVetId,
        'content': 'Will do right away. I have logged the water exchange task and will re-test tonight.',
        'image_url': null,
        'message_type': 'text',
        'timestamp': now.subtract(const Duration(hours: 1)).toIso8601String(),
      },
    ];

    for (final msg in messages) {
      await db.insert('chat_messages', msg, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _seedAnnouncements(Database db) async {
    final now = DateTime.now();
    final announcements = [
      {
        'id': 'ann-demo-1',
        'title': 'EUS Outbreak Alert',
        'description':
            'Epizootic Ulcerative Syndrome cases reported in Eastern Region earthen ponds. Disinfect nets between units and inspect fish for red ulcers.',
        'severity': 'high',
        'created_by': demoVetId,
        'creator_name': '$demoVetName (Vet)',
        'active': 1,
        'created_at': now.subtract(const Duration(days: 1)).toIso8601String(),
      },
      {
        'id': 'ann-demo-2',
        'title': 'Dry Season Aeration Advisory',
        'description':
            'Warmer afternoons lower dissolved oxygen saturation. Run paddlewheel aerators 1 hour earlier before dawn.',
        'severity': 'medium',
        'created_by': demoVetId,
        'creator_name': '$demoVetName (Vet)',
        'active': 1,
        'created_at': now.subtract(const Duration(days: 2)).toIso8601String(),
      },
      {
        'id': 'ann-demo-3',
        'title': 'Tilapia Feed Subsidy Open',
        'description':
            'Registered aquaculture farms can claim a 20% subsidy on standard 3mm floating tilapia pellets this month.',
        'severity': 'low',
        'created_by': null,
        'creator_name': 'Aquaculture Board',
        'active': 1,
        'created_at': now.subtract(const Duration(days: 4)).toIso8601String(),
      },
    ];

    for (final ann in announcements) {
      await db.insert('announcements', ann, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _seedDiseases(Database db) async {
    final symptoms = [
      'Loss of appetite', // 1
      'Lethargy', // 2
      'Fin rot', // 3
      'White spots', // 4
      'Bloating', // 5
      'Gasping at surface', // 6
      'Abnormal swimming', // 7
      'Red spots', // 8
      'Cloudy eyes', // 9
      'Scale loss', // 10
      'Cotton-like patches', // 11
      'Rapid gill movement', // 12
    ];

    final symptomIds = <String, int>{};
    for (final symptom in symptoms) {
      final id = await db.insert('symptoms', {'name': symptom});
      symptomIds[symptom] = id;
    }

    final diseases = <Map<String, dynamic>>[
      {
        'name': 'Ich (White Spot Disease)',
        'description':
            'A common protozoan parasite (Ichthyophthirius multifiliis) causing salt-grain white cysts on skin and gills.',
        'treatment':
            'Isolate affected batch, apply approved anti-parasitic bath (e.g., formalin/salt treatment), and maintain high aeration.',
        'prevention':
            'Quarantine new fingerlings for 14 days and avoid sudden temperature swings.',
        'symptoms': ['White spots', 'Loss of appetite', 'Lethargy', 'Abnormal swimming'],
      },
      {
        'name': 'Fin Rot',
        'description':
            'Bacterial infection (often Pseudomonas or Aeromonas) causing frayed, discolored, or eroding fins.',
        'treatment':
            'Perform 30% water exchanges to reduce organic load and administer vet-prescribed antibacterial feed or bath.',
        'prevention':
            'Avoid overcrowding, keep dissolved oxygen above 5 mg/L, and remove uneaten feed.',
        'symptoms': ['Fin rot', 'Loss of appetite', 'Red spots'],
      },
      {
        'name': 'Dropsy',
        'description':
            'Internal fluid retention causing a swollen abdomen and raised "pinecone" scales, usually secondary to bacterial stress.',
        'treatment':
            'Quarantine immediately, perform Epsom salt baths, and consult a vet for targeted antibiotic therapy.',
        'prevention':
            'Maintain pristine water quality, keep ammonia near zero, and rotate balanced diets.',
        'symptoms': ['Bloating', 'Loss of appetite', 'Lethargy', 'Scale loss'],
      },
      {
        'name': 'Columnaris',
        'description':
            'Fast-spreading bacterial disease (Flavobacterium columnare) creating pale or cottony lesions on mouth, fins, and back.',
        'treatment':
            'Lower water temperature slightly if above 29°C, improve aeration, and treat with potassium permanganate or prescribed antibiotics.',
        'prevention':
            'Handle fish gently during grading and maintain stable pH between 6.8 and 8.0.',
        'symptoms': ['Cotton-like patches', 'Fin rot', 'Lethargy', 'Loss of appetite'],
      },
      {
        'name': 'Aeromonas Septicemia',
        'description':
            'Systemic bacterial infection frequently seen after stress or handling injuries, showing skin ulcers and red patches.',
        'treatment':
            'Isolate severe cases, improve water clarity, and provide medicated feed prescribed by an aquaculture vet.',
        'prevention':
            'Disinfect nets and buckets between ponds and control stocking density.',
        'symptoms': ['Red spots', 'Cloudy eyes', 'Bloating', 'Scale loss'],
      },
      {
        'name': 'Gill Flukes',
        'description':
            'Microscopic monogenean parasites attacking gill tissue, reducing oxygen uptake and stressing the stock.',
        'treatment':
            'Apply targeted praziquantel or saline dip treatment and boost aeration during therapy.',
        'prevention':
            'Quarantine incoming fish and monitor gill color and breathing rate weekly.',
        'symptoms': ['Gasping at surface', 'Rapid gill movement', 'Abnormal swimming', 'Lethargy'],
      },
    ];

    for (final disease in diseases) {
      final matchedNames = disease['symptoms'] as List<String>;
      final row = Map<String, dynamic>.from(disease)..remove('symptoms');
      final diseaseId = await db.insert('diseases', row);

      for (final name in matchedNames) {
        final sid = symptomIds[name];
        if (sid != null) {
          await db.insert('disease_symptoms', {
            'disease_id': diseaseId,
            'symptom_id': sid,
          });
        }
      }
    }
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
