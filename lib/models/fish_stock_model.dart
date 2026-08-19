class FishStock {
  final String? id;
  final String species;
  final int quantity;
  final double averageWeight;
  final String source;
  final double costPerUnit;
  final DateTime dateAdded;
  final bool active;
  final String pondId;

  FishStock({
    this.id,
    required this.species,
    required this.quantity,
    required this.averageWeight,
    required this.source,
    required this.costPerUnit,
    DateTime? dateAdded,
    this.active = true,
    required this.pondId,
  }) : dateAdded = dateAdded ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'species': species,
      'quantity': quantity,
      'average_weight': averageWeight,
      'source': source,
      'cost_per_unit': costPerUnit,
      'date_added': dateAdded.toIso8601String(),
      'active': active,
      'pond_id': pondId,
    };
  }

  factory FishStock.fromMap(Map<String, dynamic> map) {
    return FishStock(
      id: map['id']?.toString(),
      species: map['species'] ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      averageWeight: (map['average_weight'] as num?)?.toDouble() ?? 0.0,
      source: map['source'] ?? '',
      costPerUnit: (map['cost_per_unit'] as num?)?.toDouble() ?? 0.0,
      dateAdded: map['date_added'] != null ? DateTime.parse(map['date_added']) : DateTime.now(),
      active: map['active'] == true || map['active'] == 1,
      pondId: map['pond_id']?.toString() ?? '',
    );
  }

  FishStock copyWith({
    String? id,
    String? species,
    int? quantity,
    double? averageWeight,
    String? source,
    double? costPerUnit,
    DateTime? dateAdded,
    bool? active,
    String? pondId,
  }) {
    return FishStock(
      id: id ?? this.id,
      species: species ?? this.species,
      quantity: quantity ?? this.quantity,
      averageWeight: averageWeight ?? this.averageWeight,
      source: source ?? this.source,
      costPerUnit: costPerUnit ?? this.costPerUnit,
      dateAdded: dateAdded ?? this.dateAdded,
      active: active ?? this.active,
      pondId: pondId ?? this.pondId,
    );
  }
}
