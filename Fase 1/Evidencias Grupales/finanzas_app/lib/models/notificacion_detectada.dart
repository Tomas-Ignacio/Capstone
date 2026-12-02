class NotificacionDetectada {
  final int? id;
  final String claveNotificacion;
  final String paqueteOrigen;
  final String contenido;
  final String fechaDetectada;
  final String estado;
  final int? transaccionId;
  final int? institucionId;

  const NotificacionDetectada({
    this.id,
    required this.claveNotificacion,
    required this.paqueteOrigen,
    required this.contenido,
    required this.fechaDetectada,
    required this.estado,
    this.transaccionId,
    this.institucionId,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'clave_notificacion': claveNotificacion,
    'paquete_origen': paqueteOrigen,
    'contenido': contenido,
    'fecha_detectada': fechaDetectada,
    'estado': estado,
    'transaccion_id': transaccionId,
    'institucion_id': institucionId,
  };

  factory NotificacionDetectada.fromMap(Map<String, dynamic> map) {
    return NotificacionDetectada(
      id: map['id'] as int?,
      claveNotificacion: map['clave_notificacion'] as String,
      paqueteOrigen: map['paquete_origen'] as String,
      contenido: map['contenido'] as String,
      fechaDetectada: map['fecha_detectada'] as String,
      estado: map['estado'] as String,
      transaccionId: map['transaccion_id'] as int?,
      institucionId: map['institucion_id'] as int?,
    );
  }
}
