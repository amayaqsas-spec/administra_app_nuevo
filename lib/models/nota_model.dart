class Nota {
  final String id;
  String? grupoId; // null = nota general
  String titulo;
  String contenido;
  DateTime fechaCreacion;
  DateTime? fechaActualizacion;

  Nota({
    required this.id,
    this.grupoId,
    required this.titulo,
    required this.contenido,
    required this.fechaCreacion,
    this.fechaActualizacion,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'grupoId': grupoId,
    'titulo': titulo,
    'contenido': contenido,
    'fechaCreacion': fechaCreacion.toIso8601String(),
    'fechaActualizacion': fechaActualizacion?.toIso8601String(),
  };

  factory Nota.fromJson(Map<String, dynamic> json) => Nota(
    id: json['id'],
    grupoId: json['grupoId'],
    titulo: json['titulo'],
    contenido: json['contenido'],
    fechaCreacion: DateTime.parse(json['fechaCreacion']),
    fechaActualizacion: json['fechaActualizacion'] != null 
        ? DateTime.parse(json['fechaActualizacion']) 
        : null,
  );

  Nota copyWith({
    String? grupoId,
    String? titulo,
    String? contenido,
    DateTime? fechaActualizacion,
  }) {
    return Nota(
      id: id,
      grupoId: grupoId ?? this.grupoId,
      titulo: titulo ?? this.titulo,
      contenido: contenido ?? this.contenido,
      fechaCreacion: fechaCreacion,
      fechaActualizacion: fechaActualizacion ?? this.fechaActualizacion,
    );
  }
}