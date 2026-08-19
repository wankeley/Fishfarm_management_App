class MaintenanceLog {
  final String? id;
  final String pondId;
  final String farmerId;
  final String taskName;
  final String category;
  final String? description;
  final String status; // 'Pending', 'In Progress', 'Completed'
  final DateTime logDate;

  MaintenanceLog({
    this.id,
    required this.pondId,
    required this.farmerId,
    required this.taskName,
    this.category = 'Water Quality',
    this.description,
    this.status = 'Pending',
    DateTime? logDate,
  }) : logDate = logDate ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'pond_id': pondId,
      'farmer_id': farmerId,
      'task_name': taskName,
      'category': category,
      'description': description,
      'status': status,
      'log_date': logDate.toIso8601String(),
    };
  }

  factory MaintenanceLog.fromMap(Map<String, dynamic> map) {
    return MaintenanceLog(
      id: map['id']?.toString(),
      pondId: map['pond_id']?.toString() ?? '',
      farmerId: map['farmer_id']?.toString() ?? '',
      taskName: map['task_name'] ?? '',
      category: map['category'] ?? 'Water Quality',
      description: map['description'],
      status: map['status'] ?? 'Pending',
      logDate: map['log_date'] != null ? DateTime.parse(map['log_date']) : DateTime.now(),
    );
  }

  MaintenanceLog copyWith({
    String? id,
    String? pondId,
    String? farmerId,
    String? taskName,
    String? category,
    String? description,
    String? status,
    DateTime? logDate,
  }) {
    return MaintenanceLog(
      id: id ?? this.id,
      pondId: pondId ?? this.pondId,
      farmerId: farmerId ?? this.farmerId,
      taskName: taskName ?? this.taskName,
      category: category ?? this.category,
      description: description ?? this.description,
      status: status ?? this.status,
      logDate: logDate ?? this.logDate,
    );
  }
}
