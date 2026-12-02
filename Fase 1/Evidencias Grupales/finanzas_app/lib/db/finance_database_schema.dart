import 'package:sqflite/sqflite.dart';

class FinanceDatabaseSchema {
  static const currentVersion = 4;

  static Future<void> create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categoria (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        tipo TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transaccion (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        categoria_id INTEGER NOT NULL,
        cuenta_id INTEGER,
        monto REAL NOT NULL,
        fecha TEXT NOT NULL,
        descripcion TEXT,
        tipo TEXT NOT NULL,
        origen TEXT NOT NULL DEFAULT 'manual',
        estado TEXT NOT NULL DEFAULT 'confirmado',
        institucion TEXT,
        hora TEXT,
        FOREIGN KEY (categoria_id) REFERENCES categoria (id),
        FOREIGN KEY (cuenta_id) REFERENCES cuenta_financiera (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE presupuesto (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        categoria_id INTEGER NOT NULL,
        monto_limite REAL NOT NULL,
        mes TEXT NOT NULL,
        FOREIGN KEY (categoria_id) REFERENCES categoria (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE meta_ahorro (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        monto_objetivo REAL NOT NULL,
        monto_actual REAL NOT NULL DEFAULT 0,
        fecha_creacion TEXT NOT NULL
      )
    ''');

    await _createFinancialSourceTables(db);
    await _createSavingsContributionTable(db);
    await _createNotificationAuditTable(db);
    await _seedDefaultCategories(db);
    await _seedCoreFinancialSources(db);
  }

  static Future<void> upgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE transaccion ADD COLUMN institucion TEXT');
      await db.execute('ALTER TABLE transaccion ADD COLUMN hora TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS meta_ahorro (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nombre TEXT NOT NULL,
          monto_objetivo REAL NOT NULL,
          monto_actual REAL NOT NULL DEFAULT 0,
          fecha_creacion TEXT NOT NULL
        )
      ''');
    }
    if (oldVersion < 4) {
      await db.execute('ALTER TABLE transaccion ADD COLUMN cuenta_id INTEGER');
      await _createFinancialSourceTables(db);
      await _createSavingsContributionTable(db);
      await _createNotificationAuditTable(db);
      await _seedCoreFinancialSources(db);
      await _migrateExistingSavingsBalances(db);
      await _linkLegacyAutomaticTransactionsToDemoAccount(db);
    }
  }

  static Future<void> _createFinancialSourceTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS institucion_financiera (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL UNIQUE,
        tipo TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cuenta_financiera (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        institucion_id INTEGER NOT NULL,
        nombre TEXT NOT NULL,
        tipo TEXT NOT NULL,
        identificador TEXT,
        activa INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (institucion_id) REFERENCES institucion_financiera (id),
        UNIQUE(institucion_id, nombre)
      )
    ''');
  }

  static Future<void> _createSavingsContributionTable(
    DatabaseExecutor db,
  ) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS aporte_ahorro (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        meta_ahorro_id INTEGER NOT NULL,
        monto REAL NOT NULL CHECK (monto > 0),
        fecha TEXT NOT NULL,
        descripcion TEXT,
        FOREIGN KEY (meta_ahorro_id) REFERENCES meta_ahorro (id)
      )
    ''');
  }

  static Future<void> _createNotificationAuditTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notificacion_detectada (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        clave_notificacion TEXT NOT NULL UNIQUE,
        paquete_origen TEXT NOT NULL,
        contenido TEXT NOT NULL,
        fecha_detectada TEXT NOT NULL,
        estado TEXT NOT NULL,
        transaccion_id INTEGER,
        institucion_id INTEGER,
        FOREIGN KEY (transaccion_id) REFERENCES transaccion (id),
        FOREIGN KEY (institucion_id) REFERENCES institucion_financiera (id)
      )
    ''');
  }

  static Future<void> _seedDefaultCategories(DatabaseExecutor db) async {
    const categories = [
      {'nombre': 'Comida', 'tipo': 'gasto'},
      {'nombre': 'Transporte', 'tipo': 'gasto'},
      {'nombre': 'Ocio', 'tipo': 'gasto'},
      {'nombre': 'Servicios', 'tipo': 'gasto'},
      {'nombre': 'Otro', 'tipo': 'gasto'},
      {'nombre': 'Sueldo', 'tipo': 'ingreso'},
      {'nombre': 'Otro ingreso', 'tipo': 'ingreso'},
    ];
    for (final category in categories) {
      await db.insert('categoria', category);
    }
  }

  static Future<void> _seedCoreFinancialSources(DatabaseExecutor db) async {
    final bancoDemoId = await _ensureInstitution(
      db,
      name: 'Banco Demo',
      type: 'demo',
    );
    await _ensureAccount(
      db,
      institutionId: bancoDemoId,
      name: 'Cuenta de demostración',
      type: 'cuenta',
      identifier: 'DEMO',
    );

    final efectivoId = await _ensureInstitution(
      db,
      name: 'Efectivo',
      type: 'efectivo',
    );
    await _ensureAccount(
      db,
      institutionId: efectivoId,
      name: 'Billetera personal',
      type: 'efectivo',
    );
  }

  static Future<int> _ensureInstitution(
    DatabaseExecutor db, {
    required String name,
    required String type,
  }) async {
    final existing = await db.query(
      'institucion_financiera',
      columns: ['id'],
      where: 'nombre = ?',
      whereArgs: [name],
      limit: 1,
    );
    if (existing.isNotEmpty) return existing.first['id'] as int;
    return db.insert('institucion_financiera', {'nombre': name, 'tipo': type});
  }

  static Future<int> _ensureAccount(
    DatabaseExecutor db, {
    required int institutionId,
    required String name,
    required String type,
    String? identifier,
  }) async {
    final existing = await db.query(
      'cuenta_financiera',
      columns: ['id'],
      where: 'institucion_id = ? AND nombre = ?',
      whereArgs: [institutionId, name],
      limit: 1,
    );
    if (existing.isNotEmpty) return existing.first['id'] as int;
    return db.insert('cuenta_financiera', {
      'institucion_id': institutionId,
      'nombre': name,
      'tipo': type,
      'identificador': identifier,
      'activa': 1,
    });
  }

  static Future<void> _migrateExistingSavingsBalances(
    DatabaseExecutor db,
  ) async {
    final goals = await db.query('meta_ahorro');
    for (final goal in goals) {
      final goalId = goal['id'] as int;
      final currentAmount = (goal['monto_actual'] as num? ?? 0).toDouble();
      if (currentAmount <= 0) continue;

      final contributionCount = Sqflite.firstIntValue(
        await db.rawQuery(
          'SELECT COUNT(*) FROM aporte_ahorro WHERE meta_ahorro_id = ?',
          [goalId],
        ),
      );
      if ((contributionCount ?? 0) > 0) continue;

      await db.insert('aporte_ahorro', {
        'meta_ahorro_id': goalId,
        'monto': currentAmount,
        'fecha': goal['fecha_creacion'],
        'descripcion': 'Saldo inicial migrado',
      });
    }
  }

  static Future<void> _linkLegacyAutomaticTransactionsToDemoAccount(
    DatabaseExecutor db,
  ) async {
    final row = await db.rawQuery(
      '''
      SELECT c.id
      FROM cuenta_financiera c
      INNER JOIN institucion_financiera i ON i.id = c.institucion_id
      WHERE i.nombre = ? AND c.nombre = ?
      LIMIT 1
    ''',
      ['Banco Demo', 'Cuenta de demostración'],
    );
    if (row.isEmpty) return;

    await db.update(
      'transaccion',
      {'cuenta_id': row.first['id'] as int},
      where: 'origen = ? AND cuenta_id IS NULL',
      whereArgs: ['automatico'],
    );
  }
}
