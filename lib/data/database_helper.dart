import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('optics.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  String hashSHA256(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> _createDB(Database db, int version) async {
    // Create users table
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL,
        pin TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // Create patients table
    await db.execute('''
      CREATE TABLE patients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        age INTEGER NOT NULL,
        gender TEXT NOT NULL,
        phone TEXT NOT NULL,
        address TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // Create visits table
    await db.execute('''
      CREATE TABLE visits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL,
        token_number TEXT UNIQUE NOT NULL,
        visit_date TEXT NOT NULL,
        visit_type TEXT NOT NULL,
        status TEXT NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (patient_id) REFERENCES patients (id) ON DELETE CASCADE
      )
    ''');

    // Create prescriptions table
    await db.execute('''
      CREATE TABLE prescriptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        visit_id INTEGER NOT NULL,
        right_sph REAL, right_cyl REAL, right_axis INTEGER, right_add REAL, right_pd REAL,
        left_sph REAL, left_cyl REAL, left_axis INTEGER, left_add REAL, left_pd REAL,
        diagnosis TEXT NOT NULL,
        doctor_notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (visit_id) REFERENCES visits (id) ON DELETE CASCADE
      )
    ''');

    // Create frames table
    await db.execute('''
      CREATE TABLE frames (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        brand TEXT NOT NULL,
        model TEXT,
        shape TEXT NOT NULL,
        color TEXT,
        material TEXT,
        gender_target TEXT NOT NULL,
        price REAL NOT NULL,
        stock_qty INTEGER NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // Create lenses table
    await db.execute('''
      CREATE TABLE lenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        material TEXT NOT NULL,
        brand TEXT,
        coating TEXT NOT NULL,
        power_range TEXT,
        price REAL NOT NULL,
        stock_qty INTEGER NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // Create orders table
    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        visit_id INTEGER NOT NULL,
        frame_id INTEGER,
        lens_id INTEGER,
        frame_price REAL,
        lens_price REAL,
        extra_charges REAL,
        total_amount REAL NOT NULL,
        advance_paid REAL NOT NULL,
        balance_due REAL NOT NULL,
        status TEXT NOT NULL,
        delivery_date TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (visit_id) REFERENCES visits (id) ON DELETE CASCADE,
        FOREIGN KEY (frame_id) REFERENCES frames (id) ON DELETE SET NULL,
        FOREIGN KEY (lens_id) REFERENCES lenses (id) ON DELETE SET NULL
      )
    ''');

    // Create settings table
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // Seed default credentials
    final nowStr = DateTime.now().toIso8601String();
    
    // Seed Users
    await db.insert('users', {
      'username': 'admin',
      'password_hash': hashSHA256('admin123'),
      'role': 'Admin',
      'pin': null,
      'created_at': nowStr,
    });

    await db.insert('users', {
      'username': 'doctor',
      'password_hash': hashSHA256('doctor123'),
      'role': 'Doctor',
      'pin': hashSHA256('123456'),
      'created_at': nowStr,
    });

    await db.insert('users', {
      'username': 'receptionist',
      'password_hash': hashSHA256('receptionist123'),
      'role': 'Receptionist',
      'pin': null,
      'created_at': nowStr,
    });

    // Seed Settings
    final defaultSettings = {
      'shop_name_ar': 'النظرات',
      'shop_name_en': 'Al-Nazarat Optics',
      'shop_address': 'Main Market, Block C, Lahore',
      'shop_phone': '03001234567',
      'shop_tagline': 'We Care For Your Vision - النظرات',
      'token_prefix': 'NZR',
      'token_auto_reset': 'true',
      'auto_logout_minutes': '10',
      'receipt_show_coatings': 'true',
      'receipt_show_pd': 'true',
    };

    for (var entry in defaultSettings.entries) {
      await db.insert('settings', {
        'key': entry.key,
        'value': entry.value,
      });
    }

    // Seed a few initial inventory items to prevent total blank views on startup
    await db.insert('frames', {
      'name': 'Aviator Gold',
      'brand': 'Ray-Ban',
      'model': 'RB3025',
      'shape': 'Full-rim',
      'color': 'Gold',
      'material': 'Metal',
      'gender_target': 'Unisex',
      'price': 12000.0,
      'stock_qty': 8,
      'notes': 'Classic Gold Aviator',
      'created_at': nowStr,
    });

    await db.insert('frames', {
      'name': 'Clubmaster Acetate',
      'brand': 'Oakley',
      'model': 'OX8156',
      'shape': 'Half-rim',
      'color': 'Black-Gold',
      'material': 'Acetate',
      'gender_target': 'Men',
      'price': 9500.0,
      'stock_qty': 4,
      'notes': 'Elegant semi-rimless',
      'created_at': nowStr,
    });

    await db.insert('frames', {
      'name': 'Liteforce Titanium',
      'brand': 'Silhouette',
      'model': 'SH5515',
      'shape': 'Rimless',
      'color': 'Silver',
      'material': 'Titanium',
      'gender_target': 'Unisex',
      'price': 18500.0,
      'stock_qty': 1, // Low stock!
      'notes': 'Ultra light frameless titanium',
      'created_at': nowStr,
    });

    await db.insert('lenses', {
      'type': 'Blue Cut',
      'material': 'CR-39',
      'brand': 'Essilor',
      'coating': 'AR, UV400, Scratch Resistant, Blue Light Filter',
      'power_range': '-6.00 to +6.00',
      'price': 3500.0,
      'stock_qty': 20,
      'notes': 'Standard digital eye strain protection',
      'created_at': nowStr,
    });

    await db.insert('lenses', {
      'type': 'Progressive / Varifocal',
      'material': 'Hi-Index 1.67',
      'brand': 'Zeiss',
      'coating': 'AR, UV400, Scratch Resistant, Hydrophobic',
      'power_range': '-8.00 to +4.00, ADD: +0.75 to +3.50',
      'price': 15000.0,
      'stock_qty': 10,
      'notes': 'Premium high-index multi-focal',
      'created_at': nowStr,
    });
  }

  // Settings helpers
  Future<String> getSetting(String key, String defaultValue) async {
    final db = await database;
    final maps = await db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
    );
    if (maps.isNotEmpty) {
      return maps.first['value'] as String;
    }
    return defaultValue;
  }

  Future<int> saveSetting(String key, String value) async {
    final db = await database;
    return await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Users Helpers
  Future<User?> authenticateUser(String username, String password) async {
    final db = await database;
    final pwdHash = hashSHA256(password);
    final maps = await db.query(
      'users',
      where: 'username = ? AND password_hash = ?',
      whereArgs: [username, pwdHash],
    );
    if (maps.isNotEmpty) {
      return User.fromMap(maps.first);
    }
    return null;
  }

  Future<User?> authenticateDoctorPin(String pin) async {
    final db = await database;
    final pinHash = hashSHA256(pin);
    final maps = await db.query(
      'users',
      where: 'role = ? AND pin = ?',
      whereArgs: ['Doctor', pinHash],
    );
    if (maps.isNotEmpty) {
      return User.fromMap(maps.first);
    }
    return null;
  }

  Future<int> updateUserPassword(String username, String newPassword) async {
    final db = await database;
    final newHash = hashSHA256(newPassword);
    return await db.update(
      'users',
      {'password_hash': newHash},
      where: 'username = ?',
      whereArgs: [username],
    );
  }

  Future<int> updateDoctorPin(String newPin) async {
    final db = await database;
    final newHash = hashSHA256(newPin);
    return await db.update(
      'users',
      {'pin': newHash},
      where: 'role = ?',
      whereArgs: ['Doctor'],
    );
  }

  // Patients Helpers
  Future<int> insertPatient(Patient patient) async {
    final db = await database;
    return await db.insert('patients', patient.toMap());
  }

  Future<List<Patient>> searchPatients(String query) async {
    final db = await database;
    final maps = await db.query(
      'patients',
      where: 'full_name LIKE ? OR phone LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => Patient.fromMap(m)).toList();
  }

  Future<Patient?> getPatientById(int id) async {
    final db = await database;
    final maps = await db.query('patients', where: 'id = ?', whereArgs: [id]);
    if (maps.isNotEmpty) {
      return Patient.fromMap(maps.first);
    }
    return null;
  }

  // Visits & Token Helper
  Future<int> insertVisit(Visit visit) async {
    final db = await database;
    return await db.insert('visits', visit.toMap());
  }

  Future<int> updateVisitStatus(int visitId, String status) async {
    final db = await database;
    return await db.update(
      'visits',
      {'status': status},
      where: 'id = ?',
      whereArgs: [visitId],
    );
  }

  Future<String> generateNextToken() async {
    final db = await database;
    final prefix = await getSetting('token_prefix', 'NZR');
    final autoReset = await getSetting('token_auto_reset', 'true') == 'true';
    final now = DateTime.now();
    final yearStr = now.year.toString();
    
    String dateFilter = '';
    List<dynamic> whereArgs = [];
    if (autoReset) {
      // Find today's visits starting with NZR-YYYY-
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      dateFilter = 'created_at LIKE ?';
      whereArgs = ['$todayStr%'];
    }

    final queryResult = await db.rawQuery('''
      SELECT token_number FROM visits 
      ${dateFilter.isNotEmpty ? 'WHERE ' + dateFilter : ''} 
      ORDER BY id DESC LIMIT 1
    ''', whereArgs);

    int nextNum = 1;
    if (queryResult.isNotEmpty) {
      final lastToken = queryResult.first['token_number'] as String;
      // Extract XXXX from NZR-YYYY-XXXX
      final parts = lastToken.split('-');
      if (parts.length >= 3) {
        final lastNumStr = parts.last;
        final parsed = int.tryParse(lastNumStr);
        if (parsed != null) {
          nextNum = parsed + 1;
        }
      }
    }

    final numberPart = nextNum.toString().padLeft(4, '0');
    return '$prefix-$yearStr-$numberPart';
  }

  Future<List<Map<String, dynamic>>> getQueueList({String? status}) async {
    final db = await database;
    String query = '''
      SELECT visits.*, patients.full_name, patients.phone, patients.age, patients.gender
      FROM visits
      INNER JOIN patients ON visits.patient_id = patients.id
    ''';
    
    List<dynamic> args = [];
    if (status != null) {
      query += ' WHERE visits.status = ?';
      args.add(status);
    } else {
      // Order by status ranking or time
      query += " WHERE visits.status != 'Done'";
    }
    
    query += ' ORDER BY visits.id ASC';
    return await db.rawQuery(query, args);
  }

  Future<List<Map<String, dynamic>>> getPatientVisitHistory(int patientId) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT visits.*, prescriptions.id AS rx_id, prescriptions.right_sph, prescriptions.right_cyl, prescriptions.right_axis, prescriptions.right_add, prescriptions.right_pd,
             prescriptions.left_sph, prescriptions.left_cyl, prescriptions.left_axis, prescriptions.left_add, prescriptions.left_pd, prescriptions.diagnosis, prescriptions.doctor_notes,
             orders.id AS order_id, orders.total_amount, orders.advance_paid, orders.balance_due, orders.status AS order_status, orders.delivery_date,
             frames.name AS frame_name, frames.brand AS frame_brand, lenses.type AS lens_type, lenses.material AS lens_material
      FROM visits
      LEFT JOIN prescriptions ON visits.id = prescriptions.visit_id
      LEFT JOIN orders ON visits.id = orders.visit_id
      LEFT JOIN frames ON orders.frame_id = frames.id
      LEFT JOIN lenses ON orders.lens_id = lenses.id
      WHERE visits.patient_id = ?
      ORDER BY visits.id DESC
    ''', [patientId]);
  }

  // Prescriptions Helpers
  Future<int> insertPrescription(Prescription rx) async {
    final db = await database;
    return await db.insert('prescriptions', rx.toMap());
  }

  Future<Prescription?> getPrescriptionByVisitId(int visitId) async {
    final db = await database;
    final maps = await db.query('prescriptions', where: 'visit_id = ?', whereArgs: [visitId]);
    if (maps.isNotEmpty) {
      return Prescription.fromMap(maps.first);
    }
    return null;
  }

  // Frames Helpers
  Future<int> insertFrame(Frame frame) async {
    final db = await database;
    return await db.insert('frames', frame.toMap());
  }

  Future<int> updateFrame(Frame frame) async {
    final db = await database;
    return await db.update('frames', frame.toMap(), where: 'id = ?', whereArgs: [frame.id]);
  }

  Future<int> deleteFrame(int id) async {
    final db = await database;
    return await db.delete('frames', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Frame>> getAllFrames() async {
    final db = await database;
    final maps = await db.query('frames', orderBy: 'id DESC');
    return maps.map((m) => Frame.fromMap(m)).toList();
  }

  Future<int> decrementFrameStock(int id) async {
    final db = await database;
    return await db.rawUpdate('UPDATE frames SET stock_qty = MAX(0, stock_qty - 1) WHERE id = ?', [id]);
  }

  // Lenses Helpers
  Future<int> insertLens(Lens lens) async {
    final db = await database;
    return await db.insert('lenses', lens.toMap());
  }

  Future<int> updateLens(Lens lens) async {
    final db = await database;
    return await db.update('lenses', lens.toMap(), where: 'id = ?', whereArgs: [lens.id]);
  }

  Future<int> deleteLens(int id) async {
    final db = await database;
    return await db.delete('lenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Lens>> getAllLenses() async {
    final db = await database;
    final maps = await db.query('lenses', orderBy: 'id DESC');
    return maps.map((m) => Lens.fromMap(m)).toList();
  }

  Future<int> decrementLensStock(int id) async {
    final db = await database;
    return await db.rawUpdate('UPDATE lenses SET stock_qty = MAX(0, stock_qty - 1) WHERE id = ?', [id]);
  }

  // Orders Helpers
  Future<int> insertOrder(Order order) async {
    final db = await database;
    final orderId = await db.insert('orders', order.toMap());
    
    // Decrement stock levels
    if (order.frameId != null) {
      await decrementFrameStock(order.frameId!);
    }
    if (order.lensId != null) {
      await decrementLensStock(order.lensId!);
    }
    
    return orderId;
  }

  Future<int> updateOrderStatus(int orderId, String status) async {
    final db = await database;
    return await db.update(
      'orders',
      {'status': status},
      where: 'id = ?',
      whereArgs: [orderId],
    );
  }

  Future<int> updateOrderDetails(Order order) async {
    final db = await database;
    return await db.update(
      'orders',
      order.toMap(),
      where: 'id = ?',
      whereArgs: [order.id],
    );
  }

  Future<List<Map<String, dynamic>>> getOrdersList({String? status}) async {
    final db = await database;
    String query = '''
      SELECT orders.*, visits.token_number, patients.full_name, patients.phone,
             frames.name AS frame_name, frames.brand AS frame_brand,
             lenses.type AS lens_type, lenses.material AS lens_material
      FROM orders
      INNER JOIN visits ON orders.visit_id = visits.id
      INNER JOIN patients ON visits.patient_id = patients.id
      LEFT JOIN frames ON orders.frame_id = frames.id
      LEFT JOIN lenses ON orders.lens_id = lenses.id
    ''';
    
    List<dynamic> args = [];
    if (status != null && status != 'All') {
      query += ' WHERE orders.status = ?';
      args.add(status);
    }
    
    query += ' ORDER BY orders.id DESC';
    return await db.rawQuery(query, args);
  }

  Future<Map<String, dynamic>?> getOrderDetailsByVisitId(int visitId) async {
    final db = await database;
    final list = await db.rawQuery('''
      SELECT orders.*, visits.token_number, visits.visit_date, patients.full_name, patients.phone, patients.age, patients.gender, patients.address,
             frames.name AS frame_name, frames.brand AS frame_brand, frames.model AS frame_model, frames.color AS frame_color,
             lenses.type AS lens_type, lenses.material AS lens_material, lenses.brand AS lens_brand, lenses.coating AS lens_coating
      FROM orders
      INNER JOIN visits ON orders.visit_id = visits.id
      INNER JOIN patients ON visits.patient_id = patients.id
      LEFT JOIN frames ON orders.frame_id = frames.id
      LEFT JOIN lenses ON orders.lens_id = lenses.id
      WHERE orders.visit_id = ?
    ''', [visitId]);
    if (list.isNotEmpty) {
      return list.first;
    }
    return null;
  }

  // Dashboard Metrics
  Future<Map<String, dynamic>> getDashboardMetrics() async {
    final db = await database;
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}%';

    // Today's Tokens count
    final tokensCountVal = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM visits WHERE created_at LIKE ?', [todayStr]
    )) ?? 0;

    // Pending Orders count
    final pendingOrdersVal = Sqflite.firstIntValue(await db.rawQuery(
      "SELECT COUNT(*) FROM orders WHERE status = 'PENDING'"
    )) ?? 0;

    // Today's Revenue (Sum of advance_paid on orders created today + sums)
    final revenueList = await db.rawQuery(
      "SELECT SUM(advance_paid) as total_rev FROM orders WHERE created_at LIKE ?", [todayStr]
    );
    final double revenueVal = revenueList.first['total_rev'] != null 
        ? (revenueList.first['total_rev'] as num).toDouble() 
        : 0.0;

    // Low Stock count (Frames stock < 2 or Lenses stock < 2)
    final lowFrames = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM frames WHERE stock_qty < 2'
    )) ?? 0;
    
    final lowLenses = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM lenses WHERE stock_qty < 2'
    )) ?? 0;

    final lowStockVal = lowFrames + lowLenses;

    return {
      'today_tokens': tokensCountVal,
      'pending_orders': pendingOrdersVal,
      'today_revenue': revenueVal,
      'low_stock_items': lowStockVal,
    };
  }

  // Data Export / Import
  Future<String> exportDatabaseToJson() async {
    final db = await database;
    final tables = ['users', 'patients', 'visits', 'prescriptions', 'frames', 'lenses', 'orders', 'settings'];
    Map<String, dynamic> exportData = {};

    for (var table in tables) {
      exportData[table] = await db.query(table);
    }

    return jsonEncode(exportData);
  }

  Future<void> importDatabaseFromJson(String jsonStr) async {
    final db = await database;
    final data = jsonDecode(jsonStr) as Map<String, dynamic>;
    
    await db.transaction((txn) async {
      for (var entry in data.entries) {
        final table = entry.key;
        final rows = entry.value as List<dynamic>;

        // Clear existing table
        await txn.delete(table);

        for (var row in rows) {
          await txn.insert(table, row as Map<String, dynamic>);
        }
      }
    });
  }

  Future<void> clearTodayTokens() async {
    final db = await database;
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}%';
    await db.delete('visits', where: 'created_at LIKE ?', whereArgs: [todayStr]);
  }

  Future<void> factoryReset() async {
    final db = await database;
    final tables = ['users', 'patients', 'visits', 'prescriptions', 'frames', 'lenses', 'orders', 'settings'];
    for (var table in tables) {
      await db.delete(table);
    }
    
    // Seed default credentials
    final nowStr = DateTime.now().toIso8601String();
    await db.insert('users', {
      'username': 'admin',
      'password_hash': hashSHA256('admin123'),
      'role': 'Admin',
      'pin': null,
      'created_at': nowStr,
    });

    await db.insert('users', {
      'username': 'doctor',
      'password_hash': hashSHA256('doctor123'),
      'role': 'Doctor',
      'pin': hashSHA256('123456'),
      'created_at': nowStr,
    });

    await db.insert('users', {
      'username': 'receptionist',
      'password_hash': hashSHA256('receptionist123'),
      'role': 'Receptionist',
      'pin': null,
      'created_at': nowStr,
    });

    final defaultSettings = {
      'shop_name_ar': 'النظرات',
      'shop_name_en': 'Al-Nazarat Optics',
      'shop_address': 'Main Market, Block C, Lahore',
      'shop_phone': '03001234567',
      'shop_tagline': 'We Care For Your Vision - النظرات',
      'token_prefix': 'NZR',
      'token_auto_reset': 'true',
      'auto_logout_minutes': '10',
      'receipt_show_coatings': 'true',
      'receipt_show_pd': 'true',
    };

    for (var entry in defaultSettings.entries) {
      await db.insert('settings', {
        'key': entry.key,
        'value': entry.value,
      });
    }
  }

  // Analytics queries for fl_chart
  Future<List<Map<String, dynamic>>> getDailyRevenueForPeriod(String period) async {
    final db = await database;
    // Return last 7 days of revenue
    // Standard SQLite date extraction
    return await db.rawQuery('''
      SELECT SUBSTR(created_at, 1, 10) as date, SUM(advance_paid) as revenue 
      FROM orders 
      GROUP BY date 
      ORDER BY date DESC 
      LIMIT 7
    ''');
  }

  Future<List<Map<String, dynamic>>> getLensTypesDistribution() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT lenses.type as type, COUNT(*) as count 
      FROM orders 
      INNER JOIN lenses ON orders.lens_id = lenses.id 
      GROUP BY type
    ''');
  }

  Future<List<Map<String, dynamic>>> getFrameBrandsSold() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT frames.brand as brand, COUNT(*) as count 
      FROM orders 
      INNER JOIN frames ON orders.frame_id = frames.id 
      GROUP BY brand
    ''');
  }
}
