class Gasto {
  final String id;
  String? grupoId; // null = gasto general
  String descripcion;
  double monto;
  DateTime fecha;
  String categoria;

  Gasto({
    required this.id,
    this.grupoId,
    required this.descripcion,
    required this.monto,
    required this.fecha,
    required this.categoria,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'grupoId': grupoId,
    'descripcion': descripcion,
    'monto': monto,
    'fecha': fecha.toIso8601String(),
    'categoria': categoria,
  };

  factory Gasto.fromJson(Map<String, dynamic> json) => Gasto(
    id: json['id'],
    grupoId: json['grupoId'],
    descripcion: json['descripcion'],
    monto: json['monto'],
    fecha: DateTime.parse(json['fecha']),
    categoria: json['categoria'],
  );

  Gasto copyWith({
    String? grupoId,
    String? descripcion,
    double? monto,
    DateTime? fecha,
    String? categoria,
  }) {
    return Gasto(
      id: id,
      grupoId: grupoId ?? this.grupoId,
      descripcion: descripcion ?? this.descripcion,
      monto: monto ?? this.monto,
      fecha: fecha ?? this.fecha,
      categoria: categoria ?? this.categoria,
    );
  }
}