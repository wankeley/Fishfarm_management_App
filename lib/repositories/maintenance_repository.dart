import 'package:flutter/foundation.dart';
import '../models/maintenance_log_model.dart';
import '../services/supabase_service.dart';

class MaintenanceRepository {
  final SupabaseService _supabaseService = SupabaseService.instance;

  static final List<MaintenanceLog> _localLogs = [
    MaintenanceLog(
      id: 'maint-001',
      pondId: 'pond-001',
      farmerId: '00000000-0000-0000-0000-000000000000',
      taskName: 'Water Quality pH & DO Test',
      category: 'Water Quality',
      description: 'Tested pH (7.2) and Dissolved Oxygen (6.8 mg/L). Optimal range.',
      status: 'Completed',
      logDate: DateTime.now().subtract(const Duration(hours: 12)),
    ),
    MaintenanceLog(
      id: 'maint-002',
      pondId: 'pond-002',
      farmerId: '00000000-0000-0000-0000-000000000000',
      taskName: 'Clean Bio-filter & Outlet Screen',
      category: 'Filter & Drainage',
      description: 'Remove sludge accumulation from inlet/outlet screen to ensure fresh water circulation.',
      status: 'Pending',
      logDate: DateTime.now(),
    ),
  ];

  Future<List<MaintenanceLog>> getByFarmerId(String farmerId) async {
    if (_supabaseService.isInitialized) {
      try {
        final response = await _supabaseService.client
            .from('maintenance_logs')
            .select()
            .eq('farmer_id', farmerId)
            .order('log_date', ascending: false);

        return (response as List).map((map) => MaintenanceLog.fromMap(map)).toList();
      } catch (e) {
        debugPrint('Supabase maintenance error: $e');
      }
    }
    return _localLogs.where((l) => l.farmerId == farmerId).toList();
  }

  Future<MaintenanceLog> addLog(MaintenanceLog log) async {
    if (_supabaseService.isInitialized) {
      try {
        final response = await _supabaseService.client
            .from('maintenance_logs')
            .insert(log.toMap())
            .select()
            .single();
        return MaintenanceLog.fromMap(response);
      } catch (e) {
        debugPrint('Supabase addLog error: $e');
      }
    }
    final newLog = log.copyWith(id: 'maint-${DateTime.now().millisecondsSinceEpoch}');
    _localLogs.insert(0, newLog);
    return newLog;
  }

  Future<void> updateStatus(String logId, String newStatus) async {
    if (_supabaseService.isInitialized) {
      try {
        await _supabaseService.client
            .from('maintenance_logs')
            .update({'status': newStatus})
            .eq('id', logId);
        return;
      } catch (e) {
        debugPrint('Supabase updateStatus error: $e');
      }
    }
    final index = _localLogs.indexWhere((l) => l.id == logId);
    if (index != -1) {
      _localLogs[index] = _localLogs[index].copyWith(status: newStatus);
    }
  }
}
