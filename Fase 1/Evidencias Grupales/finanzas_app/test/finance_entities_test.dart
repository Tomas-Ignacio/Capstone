import 'package:finanzas_app/models/aporte_ahorro.dart';
import 'package:finanzas_app/models/cuenta_financiera.dart';
import 'package:finanzas_app/models/institucion_financiera.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a financial account keeps its institution provenance', () {
    const account = CuentaFinanciera(
      id: 9,
      institucionId: 3,
      nombre: 'Cuenta de demostración',
      tipo: 'cuenta',
      institucionNombre: 'Banco Demo',
    );

    expect(account.institucionId, 3);
    expect(account.institucionNombre, 'Banco Demo');
  });

  test('a savings contribution records amount, date and goal', () {
    const contribution = AporteAhorro(
      id: 5,
      metaAhorroId: 2,
      monto: 25000,
      fecha: '2026-11-27',
      descripcion: 'Ahorro semanal',
    );

    expect(contribution.metaAhorroId, 2);
    expect(contribution.monto, 25000);
    expect(contribution.toMap()['fecha'], '2026-11-27');
  });

  test('a financial institution serializes its identifying data', () {
    const institution = InstitucionFinanciera(
      id: 3,
      nombre: 'Banco Demo',
      tipo: 'demo',
    );

    expect(institution.toMap()['nombre'], 'Banco Demo');
    expect(institution.toMap()['tipo'], 'demo');
  });
}
