class Pond {
  final String? id;
  final String name;
  final double size;
  final double depth;
  final String location;
  final PondType type;
  final bool active;
  final String farmerId;
  final DateTime createdAt;

  Pond({
    this.id,
    required this.name,
    required this.size,
    required this.depth,
    required this.location,
    required this.type,
    this.active = true,
    required this.farmerId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'size': size,
      'depth': depth,
      'location': location,
      'type': type.name,
      'active': active,
      'farmer_id': farmerId,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Pond.fromMap(Map<String, dynamic> map) {
    return Pond(
      id: map['id']?.toString(),
      name: map['name'] ?? '',
      size: (map['size'] as num?)?.toDouble() ?? 0.0,
      depth: (map['depth'] as num?)?.toDouble() ?? 0.0,
      location: map['location'] ?? '',
      type: PondType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => PondType.earthen,
      ),
      active: map['active'] == true || map['active'] == 1,
      farmerId: map['farmer_id']?.toString() ?? '',
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at']) : DateTime.now(),
    );
  }

  Pond copyWith({
    String? id,
    String? name,
    double? size,
    double? depth,
    String? location,
    PondType? type,
    bool? active,
    String? farmerId,
    DateTime? createdAt,
  }) {
    return Pond(
      id: id ?? this.id,
      name: name ?? this.name,
      size: size ?? this.size,
      depth: depth ?? this.depth,
      location: location ?? this.location,
      type: type ?? this.type,
      active: active ?? this.active,
      farmerId: farmerId ?? this.farmerId,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

enum PondType {
  earthen,
  concrete,
  lined,
  tank,
}
