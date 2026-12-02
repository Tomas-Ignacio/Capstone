import 'package:finanzas_app/db/finance_database_schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  test('v4 preserves savings balances as contribution history', () async {
    final db = await factory.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);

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
        monto REAL NOT NULL,
        fecha TEXT NOT NULL,
        descripcion TEXT,
        tipo TEXT NOT NULL,
        origen TEXT NOT NULL DEFAULT 'manual',
        estado TEXT NOT NULL DEFAULT 'confirmado',
        institucion TEXT,
        hora TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE presupuesto (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        categoria_id INTEGER NOT NULL,
        monto_limite REAL NOT NULL,
        mes TEXT NOT NULL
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
    await db.insert('meta_ahorro', {
      'nombre': 'Vacaciones',
      'monto_objetivo': 500000,
      'monto_actual': 125000,
      'fecha_creacion': '2026-01-10',
    });

    await FinanceDatabaseSchema.upgrade(db, 3, 4);

    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
    );
    final tableNames = tables.map((row) => row['name']).toSet();
    expect(
      tableNames,
      containsAll(<String>{
        'institucion_financiera',
        'cuenta_financiera',
        'notificacion_detectada',
        'aporte_ahorro',
      }),
    );

    final contributions = await db.rawQuery('''
      SELECT monto, fecha, descripcion
      FROM aporte_ahorro
      WHERE meta_ahorro_id = 1
    ''');
    expect(contributions, hasLength(1));
    expect(contributions.single['monto'], 125000);
    expect(contributions.single['fecha'], '2026-01-10');
    expect(contributions.single['descripcion'], 'Saldo inicial migrado');

    final demoAccount = await db.rawQuery('''
      SELECT c.nombre AS cuenta, i.nombre AS institucion
      FROM cuenta_financiera c
      INNER JOIN institucion_financiera i ON i.id = c.institucion_id
      WHERE i.nombre = 'Banco Demo'
    ''');
    expect(demoAccount.single['cuenta'], 'Cuenta de demostración');
  });
}
