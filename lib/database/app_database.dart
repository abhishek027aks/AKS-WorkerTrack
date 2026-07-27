import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();
  static const String _databaseName = 'aks_workertrack.db';
  Database? _database;

  Future<Database> get database async => _database ?? initialize();

  Future<Database> initialize() async {
    if (_database != null) return _database!;
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final String directory = await databaseFactory.getDatabasesPath();
    _database = await databaseFactory.openDatabase(
      path.join(directory, _databaseName),
      options: OpenDatabaseOptions(version: 3, onCreate: _createSchema, onUpgrade: _upgradeSchema),
    );
    return _database!;
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE workers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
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
    await db.execute('''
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
    await db.execute('''
      CREATE TABLE attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_id INTEGER NOT NULL REFERENCES workers(id) ON DELETE CASCADE,
        attendance_date TEXT NOT NULL,
        status TEXT NOT NULL,
        notes TEXT,
        UNIQUE(worker_id, attendance_date)
      )
    ''');
    await db.execute('''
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
    await db.execute('''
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
    await db.execute('''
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
    await db.execute('''
      CREATE TABLE settlements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_id INTEGER NOT NULL REFERENCES workers(id) ON DELETE CASCADE,
        settlement_date TEXT NOT NULL,
        amount_paid REAL NOT NULL CHECK(amount_paid >= 0),
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX attendance_date_idx ON attendance(attendance_date)');
    await db.execute('CREATE INDEX work_entries_date_idx ON work_entries(entry_date)');
    await db.execute('CREATE INDEX advances_worker_idx ON advances(worker_id)');
    await db.execute('CREATE TABLE site_workers (site_id INTEGER NOT NULL REFERENCES sites(id) ON DELETE CASCADE, worker_id INTEGER NOT NULL REFERENCES workers(id) ON DELETE CASCADE, assigned_on TEXT NOT NULL, PRIMARY KEY(site_id, worker_id))');
  }

  Future<void> _upgradeSchema(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE workers ADD COLUMN aadhaar TEXT');
      await db.execute('ALTER TABLE workers ADD COLUMN emergency_contact TEXT');
      await db.execute('ALTER TABLE workers ADD COLUMN blood_group TEXT');
      await db.execute('ALTER TABLE workers ADD COLUMN photo_path TEXT');
      await db.execute('ALTER TABLE workers ADD COLUMN archived_at TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('CREATE TABLE site_workers (site_id INTEGER NOT NULL REFERENCES sites(id) ON DELETE CASCADE, worker_id INTEGER NOT NULL REFERENCES workers(id) ON DELETE CASCADE, assigned_on TEXT NOT NULL, PRIMARY KEY(site_id, worker_id))');
    }
  }
}
