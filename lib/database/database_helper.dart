import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('fish_farming.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        // Drop and recreate for prototype
        await db.execute('DROP TABLE IF EXISTS users');
        await db.execute('DROP TABLE IF EXISTS ponds');
        await db.execute('DROP TABLE IF EXISTS fish_stocks');
        await db.execute('DROP TABLE IF EXISTS feeding_schedules');
        await db.execute('DROP TABLE IF EXISTS chat_messages');
        await _createDB(db, newVersion);
      },
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    // Users table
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

    // Ponds table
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
        created_at TEXT NOT NULL,
        FOREIGN KEY (farmer_id) REFERENCES users (id)
      )
    ''');

    // Fish stocks table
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
        pond_id TEXT NOT NULL,
        FOREIGN KEY (pond_id) REFERENCES ponds (id)
      )
    ''');

    // Feeding schedules table
    await db.execute('''
      CREATE TABLE feeding_schedules (
        id TEXT PRIMARY KEY,
        feed_type TEXT NOT NULL,
        schedule_time TEXT NOT NULL,
        quantity REAL NOT NULL,
        frequency TEXT NOT NULL,
        notes TEXT,
        active INTEGER NOT NULL DEFAULT 1,
        pond_id TEXT NOT NULL,
        FOREIGN KEY (pond_id) REFERENCES ponds (id)
      )
    ''');

    // Diseases table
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

    // Symptoms table
    await db.execute('''
      CREATE TABLE symptoms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE
      )
    ''');

    // Disease-Symptom junction table
    await db.execute('''
      CREATE TABLE disease_symptoms (
        disease_id INTEGER NOT NULL,
        symptom_id INTEGER NOT NULL,
        PRIMARY KEY (disease_id, symptom_id),
        FOREIGN KEY (disease_id) REFERENCES diseases (id),
        FOREIGN KEY (symptom_id) REFERENCES symptoms (id)
      )
    ''');

    // Chat messages table (for local notes/messages)
    await db.execute('''
      CREATE TABLE chat_messages (
        id TEXT PRIMARY KEY,
        sender_id TEXT NOT NULL,
        receiver_id TEXT NOT NULL,
        content TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        FOREIGN KEY (sender_id) REFERENCES users (id),
        FOREIGN KEY (receiver_id) REFERENCES users (id)
      )
    ''');

    // Announcements table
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

    // Sync queue for offline support
    await db.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        table_name TEXT NOT NULL,
        operation TEXT NOT NULL,
        data TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // Seed some common fish diseases
    await _seedDiseases(db);
    
    // Seed some announcements
    await _seedAnnouncements(db);
  }

  Future<void> _seedAnnouncements(Database db) async {
    final announcements = [
      {
        'id': 'ann-seed-1',
        'title': 'EUS Outbreak Alert',
        'description': 'Epizootic Ulcerative Syndrome cases reported in Eastern Region. Please monitor your ponds.',
        'severity': 'high',
        'creator_name': 'Dr. Smith (Vet)',
        'active': 1,
        'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      },
      {
        'id': 'ann-seed-2',
        'title': 'New Tilapia Feed Subsidy',
        'description': 'Government announces 20% subsidy on standard Tilapia feed for registered farmers.',
        'severity': 'low',
        'creator_name': 'Admin',
        'active': 1,
        'created_at': DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
      }
    ];

    for (var ann in announcements) {
      await db.insert('announcements', ann);
    }
  }

  Future<void> _seedDiseases(Database db) async {
    // Sample symptoms
    final symptoms = [
      'Loss of appetite',
      'Lethargy',
      'Fin rot',
      'White spots',
      'Bloating',
      'Gasping at surface',
      'Abnormal swimming',
      'Red spots',
      'Cloudy eyes',
      'Scale loss',
    ];

    for (var symptom in symptoms) {
      await db.insert('symptoms', {'name': symptom});
    }

    // Sample diseases
    final diseases = [
      {
        'name': 'Ich (White Spot Disease)',
        'description': 'A common parasitic disease caused by Ichthyophthirius multifiliis.',
        'treatment': 'Raise water temperature to 86°F and add aquarium salt. Use commercial ich medication.',
        'prevention': 'Quarantine new fish. Maintain good water quality.',
        'symptoms': [4, 1, 2], // White spots, Loss of appetite, Lethargy
      },
      {
        'name': 'Fin Rot',
        'description': 'Bacterial infection causing fin deterioration.',
        'treatment': 'Improve water quality. Use antibacterial medication.',
        'prevention': 'Regular water changes. Avoid overcrowding.',
        'symptoms': [3, 1], // Fin rot, Loss of appetite
      },
      {
        'name': 'Dropsy',
        'description': 'Fluid retention causing swelling and raised scales.',
        'treatment': 'Isolate fish. Use antibacterial food and Epsom salt baths.',
        'prevention': 'Maintain water quality. Avoid stress.',
        'symptoms': [5, 1, 2], // Bloating, Loss of appetite, Lethargy
      },
    ];

    for (var disease in diseases) {
      final symptoms = disease['symptoms'] as List<int>;
      disease.remove('symptoms');
      
      final diseaseId = await db.insert('diseases', disease);
      
      for (var symptomId in symptoms) {
        await db.insert('disease_symptoms', {
          'disease_id': diseaseId,
          'symptom_id': symptomId,
        });
      }
    }
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
