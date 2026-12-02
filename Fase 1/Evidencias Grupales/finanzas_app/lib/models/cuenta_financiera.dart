class CuentaFinanciera {
  final int? id;
  final int institucionId;
  final String nombre;
  final String tipo;
  final String? identificador;
  final bool activa;
  final String? institucionNombre;

  const CuentaFinanciera({
    this.id,
    required this.institucionId,
    required this.nombre,
    required this.tipo,
    this.identificador,
    this.activa = true,
    this.institucionNombre,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'institucion_id': institucionId,
    'nombre': nombre,
    'tipo': tipo,
    'identificador': identificador,
    'activa': activa ? 1 : 0,
  };

  factory CuentaFinanciera.fromMap(Map<String, dynamic> map) {
    return CuentaFinanciera(
      id: map['id'] as int?,
      institucionId: map['institucion_id'] as int,
      nombre: map['nombre'] as String,
      tipo: map['tipo'] as String,
      identificador: map['identificador'] as String?,
      activa: (map['activa'] as num? ?? 1) == 1,
      institucionNombre: map['institucion_nombre'] as String?,
    );
  }
}
