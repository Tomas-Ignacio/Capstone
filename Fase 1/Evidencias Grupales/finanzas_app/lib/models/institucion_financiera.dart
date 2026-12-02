class InstitucionFinanciera {
  final int? id;
  final String nombre;
  final String tipo;

  const InstitucionFinanciera({
    this.id,
    required this.nombre,
    required this.tipo,
  });

  Map<String, dynamic> toMap() => {'id': id, 'nombre': nombre, 'tipo': tipo};

  factory InstitucionFinanciera.fromMap(Map<String, dynamic> map) {
    return InstitucionFinanciera(
      id: map['id'] as int?,
      nombre: map['nombre'] as String,
      tipo: map['tipo'] as String,
    );
  }
}
