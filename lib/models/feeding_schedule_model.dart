class FeedingSchedule {
  final String? id;
  final String feedType;
  final String scheduleTime; // HH:mm format
  final double quantity;
  final String frequency;
  final String? notes;
  final bool active;
  final String pondId;

  FeedingSchedule({
    this.id,
    required this.feedType,
    required this.scheduleTime,
    required this.quantity,
    required this.frequency,
    this.notes,
    this.active = true,
    required this.pondId,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'feed_type': feedType,
      'schedule_time': scheduleTime,
      'quantity': quantity,
      'frequency': frequency,
      'notes': notes,
      'active': active,
      'pond_id': pondId,
    };
  }

  factory FeedingSchedule.fromMap(Map<String, dynamic> map) {
    return FeedingSchedule(
      id: map['id']?.toString(),
      feedType: map['feed_type'] ?? '',
      scheduleTime: map['schedule_time'] ?? '08:00',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0.0,
      frequency: map['frequency'] ?? 'Daily',
      notes: map['notes'],
      active: map['active'] == true || map['active'] == 1,
      pondId: map['pond_id']?.toString() ?? '',
    );
  }

  FeedingSchedule copyWith({
    String? id,
    String? feedType,
    String? scheduleTime,
    double? quantity,
    String? frequency,
    String? notes,
    bool? active,
    String? pondId,
  }) {
    return FeedingSchedule(
      id: id ?? this.id,
      feedType: feedType ?? this.feedType,
      scheduleTime: scheduleTime ?? this.scheduleTime,
      quantity: quantity ?? this.quantity,
      frequency: frequency ?? this.frequency,
      notes: notes ?? this.notes,
      active: active ?? this.active,
      pondId: pondId ?? this.pondId,
    );
  }
}
