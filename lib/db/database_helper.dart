import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    // NUEVA VERSIÓN PARA QUE GUARDE LOS GASTOS
    _database = await _initDB('wonderful_final_v7.db'); 
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    // 1. Tours
    await db.execute('''
      CREATE TABLE tours (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        date TEXT,
        price REAL,
        status INTEGER DEFAULT 0
      )
    ''');

    // 2. Clientes
    await db.execute('''
      CREATE TABLE clients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tour_id INTEGER,
        name TEXT,
        seats INTEGER DEFAULT 1,
        pickup_location TEXT,
        pickup_time TEXT DEFAULT 'Pendiente',
        is_picked_up INTEGER DEFAULT 0,
        manual_added INTEGER DEFAULT 0,
        total_price REAL DEFAULT 0.0,
        paid REAL DEFAULT 0.0,
        paid_status INTEGER DEFAULT 0,
        position INTEGER DEFAULT 0
      )
    ''');

    // 3. Itinerario
    await db.execute('''
      CREATE TABLE itinerary (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tour_id INTEGER,
        event_name TEXT,
        event_location TEXT,
        event_time TEXT DEFAULT 'Pendiente',
        position INTEGER DEFAULT 0
      )
    ''');

    // 4. Pagos Clientes
    await db.execute('''
      CREATE TABLE client_payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_id INTEGER,
        amount REAL,
        payment_method TEXT,
        date TEXT
      )
    ''');

    // 5. GASTOS (ESTA ES LA TABLA QUE TE ESTABA FALLANDO)
    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tour_id INTEGER,
        description TEXT,
        amount REAL,
        category TEXT,        -- columna vieja por si acaso
        payment_method TEXT,  -- NUEVA COLUMNA NECESARIA
        expense_type TEXT     -- NUEVA COLUMNA NECESARIA (Tour, Mio, Tercero)
      )
    ''');
  }

  // Métodos
  Future<int> insertTour(Map<String, dynamic> row) async => await (await instance.database).insert('tours', row);
  Future<List<Map<String, dynamic>>> queryAllTours() async => await (await instance.database).query('tours', orderBy: 'id DESC');
}