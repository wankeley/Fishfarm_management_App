class Announcement {
  final String? id;
  final String title;
  final String description;
  final String severity; // 'low', 'medium', 'high', 'critical'
  final String? createdBy; // vet/admin user ID
  final String? creatorName;
  final bool active;
  final DateTime createdAt;

  Announcement({
    this.id,
    required this.title,
    required this.description,
    this.severity = 'medium',
    this.createdBy,
    this.creatorName,
    this.active = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'description': description,
      'severity': severity,
      'created_by': createdBy,
      'creator_name': creatorName,
      'active': active,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Announcement.fromMap(Map<String, dynamic> map) {
    return Announcement(
      id: map['id']?.toString(),
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      severity: map['severity'] ?? 'medium',
      createdBy: map['created_by']?.toString(),
      creatorName: map['creator_name'],
      active: map['active'] == true || map['active'] == 1,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
    );
  }

  Announcement copyWith({
    String? id,
    String? title,
    String? description,
    String? severity,
    String? createdBy,
    String? creatorName,
    bool? active,
    DateTime? createdAt,
  }) {
    return Announcement(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      severity: severity ?? this.severity,
      createdBy: createdBy ?? this.createdBy,
      creatorName: creatorName ?? this.creatorName,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
