import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/aporte_ahorro.dart';
import '../models/categoria.dart';
import '../models/cuenta_financiera.dart';
import '../models/institucion_financiera.dart';
import '../models/meta_ahorro.dart';
import '../models/notificacion_detectada.dart';
import '../models/presupuesto.dart';
import '../models/transaccion.dart';
import '../services/demo_data_builder.dart';
import 'finance_database_schema.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'finanzas.db');

    return await openDatabase(
      path,
      version: FinanceDatabaseSchema.currentVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await FinanceDatabaseSchema.create(db, version);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    await FinanceDatabaseSchema.upgrade(db, oldVersion, newVersion);
  }
  // ---------------- Categoria ----------------

  Future<int> insertCategoria(Categoria categoria) async {
    final db = await database;
    return await db.insert('categoria', categoria.toMap());
  }

  Future<List<Categoria>> getCategorias({String? tipo}) async {
    final db = await database;
    final maps = tipo == null
        ? await db.query('categoria', orderBy: 'nombre')
        : await db.query(
            'categoria',
            where: 'tipo = ?',
            whereArgs: [tipo],
            orderBy: 'nombre',
          );
    return maps.map((m) => Categoria.fromMap(m)).toList();
  }

  Future<bool> categoriaEstaEnUso(int categoriaId) async {
    final db = await database;
    final movimientos = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM transaccion WHERE categoria_id = ?',
        [categoriaId],
      ),
    );
    final presupuestos = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM presupuesto WHERE categoria_id = ?',
        [categoriaId],
      ),
    );
    return (movimientos ?? 0) > 0 || (presupuestos ?? 0) > 0;
  }

  Future<int> deleteCategoria(int categoriaId) async {
    final db = await database;
    return db.delete('categoria', where: 'id = ?', whereArgs: [categoriaId]);
  }

  // ---------------- Instituciones y cuentas ----------------

  Future<List<InstitucionFinanciera>> getInstitucionesFinancieras() async {
    final db = await database;
    final maps = await db.query(
      'institucion_financiera',
      orderBy: 'nombre COLLATE NOCASE',
    );
    return maps.map(InstitucionFinanciera.fromMap).toList();
  }

  Future<List<CuentaFinanciera>> getCuentasActivas() async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT c.*, i.nombre AS institucion_nombre
      FROM cuenta_financiera c
      INNER JOIN institucion_financiera i ON i.id = c.institucion_id
      WHERE c.activa = 1
      ORDER BY i.nombre COLLATE NOCASE, c.nombre COLLATE NOCASE
    ''');
    return maps.map(CuentaFinanciera.fromMap).toList();
  }

  Future<CuentaFinanciera?> getCuentaFinanciera(int id) async {
    final db = await database;
    final maps = await db.rawQuery(
      '''
      SELECT c.*, i.nombre AS institucion_nombre
      FROM cuenta_financiera c
      INNER JOIN institucion_financiera i ON i.id = c.institucion_id
      WHERE c.id = ?
      LIMIT 1
    ''',
      [id],
    );
    if (maps.isEmpty) return null;
    return CuentaFinanciera.fromMap(maps.first);
  }

  Future<int> insertInstitucionFinanciera(
    InstitucionFinanciera institucion,
  ) async {
    final db = await database;
    final values = institucion.toMap()..remove('id');
    return db.insert('institucion_financiera', values);
  }

  Future<int> insertCuentaFinanciera(CuentaFinanciera cuenta) async {
    final db = await database;
    final values = cuenta.toMap()..remove('id');
    return db.insert('cuenta_financiera', values);
  }

  Future<CuentaFinanciera> crearCuentaConInstitucion({
    required String nombreInstitucion,
    required String nombreCuenta,
    String tipoInstitucion = 'banco',
    String tipoCuenta = 'cuenta',
    String? identificador,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      final institutionRows = await txn.query(
        'institucion_financiera',
        columns: ['id', 'nombre'],
        where: 'nombre = ? COLLATE NOCASE',
        whereArgs: [nombreInstitucion.trim()],
        limit: 1,
      );
      final institutionId = institutionRows.isEmpty
          ? await txn.insert('institucion_financiera', {
              'nombre': nombreInstitucion.trim(),
              'tipo': tipoInstitucion,
            })
          : institutionRows.first['id'] as int;

      final accountRows = await txn.query(
        'cuenta_financiera',
        where: 'institucion_id = ? AND nombre = ? COLLATE NOCASE',
        whereArgs: [institutionId, nombreCuenta.trim()],
        limit: 1,
      );
      final accountId = accountRows.isEmpty
          ? await txn.insert('cuenta_financiera', {
              'institucion_id': institutionId,
              'nombre': nombreCuenta.trim(),
              'tipo': tipoCuenta,
              'identificador': identificador?.trim(),
              'activa': 1,
            })
          : accountRows.first['id'] as int;

      return CuentaFinanciera(
        id: accountId,
        institucionId: institutionId,
        nombre: nombreCuenta.trim(),
        tipo: tipoCuenta,
        identificador: identificador?.trim(),
        institucionNombre: institutionRows.isEmpty
            ? nombreInstitucion.trim()
            : institutionRows.first['nombre'] as String,
      );
    });
  }

  // ---------------- Transaccion ----------------

  Future<int> insertTransaccion(Transaccion t) async {
    final db = await database;
    return await db.insert('transaccion', t.toMap());
  }

  Future<List<Transaccion>> getTransacciones({int? limite}) async {
    final db = await database;
    final maps = await db.query(
      'transaccion',
      orderBy: 'fecha DESC, id DESC',
      limit: limite,
    );
    return maps.map((m) => Transaccion.fromMap(m)).toList();
  }

  Future<List<Transaccion>> getTransaccionesPorMes(String mes) async {
    // mes en formato 'yyyy-MM'
    final db = await database;
    final maps = await db.query(
      'transaccion',
      where: "fecha LIKE ?",
      whereArgs: ['$mes%'],
      orderBy: 'fecha DESC, id DESC',
    );
    return maps.map((m) => Transaccion.fromMap(m)).toList();
  }

  Future<int> deleteTransaccion(int id) async {
    final db = await database;
    return await db.delete('transaccion', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateCategoriaTransaccion(int id, int categoriaId) async {
    final db = await database;
    return db.update(
      'transaccion',
      {'categoria_id': categoriaId},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<NotificacionDetectada>> getNotificacionesDetectadas({
    int? limite,
  }) async {
    final db = await database;
    final maps = await db.query(
      'notificacion_detectada',
      orderBy: 'fecha_detectada DESC, id DESC',
      limit: limite,
    );
    return maps.map(NotificacionDetectada.fromMap).toList();
  }

  Future<double> getTotalPorTipo(String tipo, {String? mes}) async {
    final db = await database;
    final where = mes != null ? "tipo = ? AND fecha LIKE ?" : "tipo = ?";
    final whereArgs = mes != null ? [tipo, '$mes%'] : [tipo];
    final result = await db.rawQuery(
      'SELECT SUM(monto) as total FROM transaccion WHERE $where',
      whereArgs,
    );
    final total = result.first['total'];
    return total == null ? 0.0 : (total as num).toDouble();
  }

  /// Devuelve un mapa {nombre_categoria: total_gastado} para el mes indicado
  /// (o para todos los tiempos si mes es null). Solo considera gastos.
  Future<Map<String, double>> getGastosPorCategoria({String? mes}) async {
    final db = await database;
    final where = mes != null
        ? "t.tipo = 'gasto' AND t.fecha LIKE ?"
        : "t.tipo = 'gasto'";
    final whereArgs = mes != null ? ['$mes%'] : <String>[];

    final result = await db.rawQuery('''
      SELECT c.nombre as nombre, SUM(t.monto) as total
      FROM transaccion t
      INNER JOIN categoria c ON c.id = t.categoria_id
      WHERE $where
      GROUP BY c.nombre
      ORDER BY total DESC
    ''', whereArgs);

    final Map<String, double> out = {};
    for (final row in result) {
      out[row['nombre'] as String] = (row['total'] as num).toDouble();
    }
    return out;
  }

  // ---------------- Presupuesto ----------------

  Future<int> insertOrUpdatePresupuesto(Presupuesto p) async {
    final db = await database;
    final existentes = await db.query(
      'presupuesto',
      where: 'categoria_id = ? AND mes = ?',
      whereArgs: [p.categoriaId, p.mes],
    );
    if (existentes.isNotEmpty) {
      final id = existentes.first['id'] as int;
      await db.update(
        'presupuesto',
        p.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      return id;
    }
    return await db.insert('presupuesto', p.toMap());
  }

  Future<List<Presupuesto>> getPresupuestos(String mes) async {
    final db = await database;
    final maps = await db.query(
      'presupuesto',
      where: 'mes = ?',
      whereArgs: [mes],
    );
    return maps.map((m) => Presupuesto.fromMap(m)).toList();
  }

  Future<int> deletePresupuesto(int id) async {
    final db = await database;
    return db.delete('presupuesto', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Metas de ahorro ----------------

  Future<List<MetaAhorro>> getMetasAhorro() async {
    final db = await database;
    final maps = await db.query('meta_ahorro', orderBy: 'id DESC');
    return maps.map((m) => MetaAhorro.fromMap(m)).toList();
  }

  Future<int> insertMetaAhorro(MetaAhorro meta) async {
    final db = await database;
    return db.transaction((txn) async {
      final id = await txn.insert('meta_ahorro', meta.toMap());
      if (meta.montoActual > 0) {
        await txn.insert('aporte_ahorro', {
          'meta_ahorro_id': id,
          'monto': meta.montoActual,
          'fecha': meta.fechaCreacion,
          'descripcion': 'Aporte inicial',
        });
      }
      return id;
    });
  }

  Future<int> updateMetaAhorro(MetaAhorro meta) async {
    final db = await database;
    final valores = {
      'nombre': meta.nombre,
      'monto_objetivo': meta.montoObjetivo,
    };
    return db.update(
      'meta_ahorro',
      valores,
      where: 'id = ?',
      whereArgs: [meta.id],
    );
  }

  Future<int> deleteMetaAhorro(int id) async {
    final db = await database;
    return db.transaction((txn) async {
      await txn.delete(
        'aporte_ahorro',
        where: 'meta_ahorro_id = ?',
        whereArgs: [id],
      );
      return txn.delete('meta_ahorro', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<AporteAhorro>> getAportesAhorro(int metaAhorroId) async {
    final db = await database;
    final maps = await db.query(
      'aporte_ahorro',
      where: 'meta_ahorro_id = ?',
      whereArgs: [metaAhorroId],
      orderBy: 'fecha DESC, id DESC',
    );
    return maps.map(AporteAhorro.fromMap).toList();
  }

  Future<int> agregarAporteAhorro(AporteAhorro aporte) async {
    if (aporte.monto <= 0) {
      throw ArgumentError.value(
        aporte.monto,
        'aporte.monto',
        'Debe ser mayor que cero',
      );
    }
    final db = await database;
    return db.transaction((txn) async {
      final aporteId = await txn.insert('aporte_ahorro', aporte.toMap());
      final totals = await txn.rawQuery(
        'SELECT COALESCE(SUM(monto), 0) AS total FROM aporte_ahorro WHERE meta_ahorro_id = ?',
        [aporte.metaAhorroId],
      );
      final total = (totals.first['total'] as num?)?.toDouble() ?? 0.0;
      await txn.update(
        'meta_ahorro',
        {'monto_actual': total},
        where: 'id = ?',
        whereArgs: [aporte.metaAhorroId],
      );
      return aporteId;
    });
  }

  /// Borra datos monetarios de demostraciÃ³n y conserva las categorÃ­as.
  Future<void> reiniciarDatosDePrueba() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('notificacion_detectada');
      await txn.delete('transaccion');
      await txn.delete('presupuesto');
      await txn.delete('aporte_ahorro');
      await txn.delete('meta_ahorro');
    });
  }

  /// Reemplaza los datos monetarios por un escenario local para demostraciones.
  Future<void> cargarEjemploDeSeisMeses({DateTime? fechaReferencia}) async {
    final db = await database;
    final scenario = DemoDataBuilder.build(referenceDate: fechaReferencia);

    await db.transaction((txn) async {
      await txn.delete('notificacion_detectada');
      await txn.delete('transaccion');
      await txn.delete('presupuesto');
      await txn.delete('aporte_ahorro');
      await txn.delete('meta_ahorro');

      final categoryIds = <String, int>{};
      for (final transaction in scenario.transactions) {
        final key = '${transaction.type}:${transaction.category}';
        final categoryId =
            categoryIds[key] ??
            await _findOrCreateCategory(
              txn,
              name: transaction.category,
              type: transaction.type,
            );
        categoryIds[key] = categoryId;
        await txn.insert('transaccion', {
          'categoria_id': categoryId,
          'monto': transaction.amount,
          'fecha': transaction.date,
          'descripcion': transaction.description,
          'tipo': transaction.type,
          'origen': 'manual',
          'estado': 'confirmado',
          'hora': '12:00:00',
        });
      }

      for (final budget in scenario.budgets) {
        final key = 'gasto:${budget.category}';
        final categoryId =
            categoryIds[key] ??
            await _findOrCreateCategory(
              txn,
              name: budget.category,
              type: 'gasto',
            );
        categoryIds[key] = categoryId;
        await txn.insert('presupuesto', {
          'categoria_id': categoryId,
          'monto_limite': budget.amountLimit,
          'mes': budget.month,
        });
      }

      for (final savingsGoal in scenario.savingsGoals) {
        final goalId = await txn.insert('meta_ahorro', {
          'nombre': savingsGoal.name,
          'monto_objetivo': savingsGoal.targetAmount,
          'monto_actual': savingsGoal.currentAmount,
          'fecha_creacion': savingsGoal.createdAt,
        });
        if (savingsGoal.currentAmount > 0) {
          await txn.insert('aporte_ahorro', {
            'meta_ahorro_id': goalId,
            'monto': savingsGoal.currentAmount,
            'fecha': savingsGoal.createdAt,
            'descripcion': 'Saldo inicial del escenario',
          });
        }
      }
    });
  }

  Future<int> _findOrCreateCategory(
    Transaction txn, {
    required String name,
    required String type,
  }) async {
    final existing = await txn.query(
      'categoria',
      columns: ['id'],
      where: 'nombre = ? AND tipo = ?',
      whereArgs: [name, type],
      limit: 1,
    );
    if (existing.isNotEmpty) return existing.first['id'] as int;

    return txn.insert('categoria', {'nombre': name, 'tipo': type});
  }
}
