class Grupo {
  final String id;
  String nombre;
  String nombreMaestro;
  int cantidadNinos;
  double cantidadInicial; // Presupuesto inicial del grupo
  final DateTime fechaCreacion;

  Grupo({
    required this.id,
    required this.nombre,
    required this.nombreMaestro,
    required this.cantidadNinos,
    required this.cantidadInicial,
    required this.fechaCreacion,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'nombreMaestro': nombreMaestro,
    'cantidadNinos': cantidadNinos,
    'cantidadInicial': cantidadInicial,
    'fechaCreacion': fechaCreacion.toIso8601String(),
  };

  factory Grupo.fromJson(Map<String, dynamic> json) => Grupo(
    id: json['id'],
    nombre: json['nombre'],
    nombreMaestro: json['nombreMaestro'] ?? '',
    cantidadNinos: json['cantidadNinos'],
    cantidadInicial: json['cantidadInicial']?.toDouble() ?? 0.0,
    fechaCreacion: DateTime.parse(json['fechaCreacion']),
  );

  Grupo copyWith({
    String? nombre,
    String? nombreMaestro,
    int? cantidadNinos,
    double? cantidadInicial,
  }) {
    return Grupo(
      id: id,
      nombre: nombre ?? this.nombre,
      nombreMaestro: nombreMaestro ?? this.nombreMaestro,
      cantidadNinos: cantidadNinos ?? this.cantidadNinos,
      cantidadInicial: cantidadInicial ?? this.cantidadInicial,
      fechaCreacion: fechaCreacion,
    );
  }

  // Calcular el saldo disponible (cantidadInicial - gastos)
  double getSaldoDisponible(double gastosTotales) {
    return cantidadInicial - gastosTotales;
  }
}