class WaterQualityReading {
  final String? id;
  final String pondId;
  final double ph;
  final double temperature;
  final double dissolvedOxygen;
  final double? ammonia;
  final DateTime recordedAt;

  WaterQualityReading({
    this.id,
    required this.pondId,
    required this.ph,
    required this.temperature,
    required this.dissolvedOxygen,
    this.ammonia,
    DateTime? recordedAt,
  }) : recordedAt = recordedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'pond_id': pondId,
      'ph': ph,
      'temperature': temperature,
      'dissolved_oxygen': dissolvedOxygen,
      if (ammonia != null) 'ammonia': ammonia,
      'recorded_at': recordedAt.toIso8601String(),
    };
  }

  factory WaterQualityReading.fromMap(Map<String, dynamic> map) {
    return WaterQualityReading(
      id: map['id']?.toString(),
      pondId: map['pond_id']?.toString() ?? '',
      ph: (map['ph'] as num?)?.toDouble() ?? 7.0,
      temperature: (map['temperature'] as num?)?.toDouble() ?? 25.0,
      dissolvedOxygen: (map['dissolved_oxygen'] as num?)?.toDouble() ?? 6.5,
      ammonia: (map['ammonia'] as num?)?.toDouble(),
      recordedAt: map['recorded_at'] != null ? DateTime.parse(map['recorded_at']) : DateTime.now(),
    );
  }

  WaterQualityReading copyWith({
    String? id,
    String? pondId,
    double? ph,
    double? temperature,
    double? dissolvedOxygen,
    double? ammonia,
    DateTime? recordedAt,
  }) {
    return WaterQualityReading(
      id: id ?? this.id,
      pondId: pondId ?? this.pondId,
      ph: ph ?? this.ph,
      temperature: temperature ?? this.temperature,
      dissolvedOxygen: dissolvedOxygen ?? this.dissolvedOxygen,
      ammonia: ammonia ?? this.ammonia,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }
}
