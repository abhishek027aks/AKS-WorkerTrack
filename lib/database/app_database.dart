import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const String _databaseName = 'aks_workertrack.db';
  static const int _databaseVersion = 4;

  Database? _database;

  /// Returns the single database instance, initializing it if necessary.
  Future<Database> get database async => _database ??= await _initialize();

  Future<Database> _initialize() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    
    final String directory = await databaseFactory.getDatabasesPath();
    final String dbPath = path.join(directory, _databaseName);

    _database = await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _databaseVersion,
        onConfigure: _onConfigure,
        onCreate: _createSchema,
        onUpgrade: _upgradeSchema,
      ),
    );
    return _database!;
  }

  /// Explicitly enforces foreign key constraints in SQLite.
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Creates full database schema and indexes wrapped in a batch for atomicity.
  Future<void> _createSchema(Database db, int version) async {
    final Batch batch = db.batch();

    // 1. Workers Table
    batch.execute('''
      CREATE TABLE workers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        gender TEXT,
        mobile TEXT,
        address TEXT,
        aadhaar TEXT,
        emergency_contact TEXT,
        blood_group TEXT,
        photo_path TEXT,
        daily_wage REAL NOT NULL DEFAULT 0,
        overtime_rate REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'active',
        joined_on TEXT NOT NULL,
        notes TEXT,
        archived_at TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 2. Sites Table
    batch.execute('''
      CREATE TABLE sites (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        client_name TEXT,
        address TEXT,
        status TEXT NOT NULL DEFAULT 'active',
        start_date TEXT,
        end_date TEXT,
        description TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 3. Attendance Table
    batch.execute('''
      CREATE TABLE attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_id INTEGER NOT NULL REFERENCES workers(id) ON DELETE CASCADE,
        attendance_date TEXT NOT NULL,
        status TEXT NOT NULL,
        notes TEXT,
        UNIQUE(worker_id, attendance_date)
      )
    ''');

    // 4. Advances Table
    batch.execute('''
      CREATE TABLE advances (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_id INTEGER NOT NULL REFERENCES workers(id) ON DELETE CASCADE,
        advance_date TEXT NOT NULL,
        amount REAL NOT NULL CHECK(amount >= 0),
        reason TEXT,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 5. Work Entries Table
    batch.execute('''
      CREATE TABLE work_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_id INTEGER NOT NULL REFERENCES workers(id) ON DELETE CASCADE,
        site_id INTEGER REFERENCES sites(id) ON DELETE SET NULL,
        entry_date TEXT NOT NULL,
        description TEXT NOT NULL,
        quantity REAL,
        work_value REAL NOT NULL CHECK(work_value >= 0),
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 6. Material Issues Table
    batch.execute('''
      CREATE TABLE material_issues (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_id INTEGER REFERENCES workers(id) ON DELETE SET NULL,
        site_id INTEGER REFERENCES sites(id) ON DELETE SET NULL,
        material_name TEXT NOT NULL,
        quantity REAL NOT NULL CHECK(quantity > 0),
        issue_date TEXT NOT NULL,
        return_date TEXT,
        status TEXT NOT NULL DEFAULT 'issued',
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 7. Settlements Table
    batch.execute('''
      CREATE TABLE settlements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_id INTEGER NOT NULL REFERENCES workers(id) ON DELETE CASCADE,
        settlement_date TEXT NOT NULL,
        amount_paid REAL NOT NULL CHECK(amount_paid >= 0),
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // 8. Site Workers Table (Junction Table)
    batch.execute('''
      CREATE TABLE site_workers (
        site_id INTEGER NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
        worker_id INTEGER NOT NULL REFERENCES workers(id) ON DELETE CASCADE,
        assigned_on TEXT NOT NULL,
        PRIMARY KEY(site_id, worker_id)
      )
    ''');

    // Indexes for query performance optimization
    batch.execute('CREATE INDEX attendance_date_idx ON attendance(attendance_date)');
    batch.execute('CREATE INDEX attendance_worker_idx ON attendance(worker_id)');
    batch.execute('CREATE INDEX work_entries_date_idx ON work_entries(entry_date)');
    batch.execute('CREATE INDEX work_entries_worker_idx ON work_entries(worker_id)');
    batch.execute('CREATE INDEX advances_worker_idx ON advances(worker_id)');
    batch.execute('CREATE INDEX settlements_worker_idx ON settlements(worker_id)');
    batch.execute('CREATE INDEX site_workers_worker_idx ON site_workers(worker_id)');

    await batch.commit(noResult: true);
  }

  /// Incremental schema upgrades for existing local databases.
  Future<void> _upgradeSchema(Database db, int oldVersion, int newVersion) async {
    final Batch batch = db.batch();

    if (oldVersion < 2) {
      batch.execute('ALTER TABLE workers ADD COLUMN aadhaar TEXT');
      batch.execute('ALTER TABLE workers ADD COLUMN emergency_contact TEXT');
      batch.execute('ALTER TABLE workers ADD COLUMN blood_group TEXT');
      batch.execute('ALTER TABLE workers ADD COLUMN photo_path TEXT');
      batch.execute('ALTER TABLE workers ADD COLUMN archived_at TEXT');
    }

    if (oldVersion < 3) {
      batch.execute('''
        CREATE TABLE IF NOT EXISTS site_workers (
          site_id INTEGER NOT NULL REFERENCES sites(id) ON DELETE CASCADE,
          worker_id INTEGER NOT NULL REFERENCES workers(id) ON DELETE CASCADE,
          assigned_on TEXT NOT NULL,
          PRIMARY KEY(site_id, worker_id)
        )
      ''');
      batch.execute('CREATE INDEX IF NOT EXISTS site_workers_worker_idx ON site_workers(worker_id)');
    }

    if (oldVersion < 4) {
      batch.execute('ALTER TABLE workers ADD COLUMN gender TEXT');
    }

    await batch.commit(noResult: true);
  }

  /// Closes the database connection safely.
  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}