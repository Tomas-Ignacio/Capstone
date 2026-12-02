class AporteAhorro {
  final int? id;
  final int metaAhorroId;
  final double monto;
  final String fecha;
  final String descripcion;

  const AporteAhorro({
    this.id,
    required this.metaAhorroId,
    required this.monto,
    required this.fecha,
    this.descripcion = '',
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'meta_ahorro_id': metaAhorroId,
    'monto': monto,
    'fecha': fecha,
    'descripcion': descripcion,
  };

  factory AporteAhorro.fromMap(Map<String, dynamic> map) {
    return AporteAhorro(
      id: map['id'] as int?,
      metaAhorroId: map['meta_ahorro_id'] as int,
      monto: (map['monto'] as num).toDouble(),
      fecha: map['fecha'] as String,
      descripcion: map['descripcion'] as String? ?? '',
    );
  }
}
