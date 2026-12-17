import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_config.dart';
import '../models/farm_field.dart';
import '../../irrigation/models/irrigation_event.dart';
import '../../irrigation/models/irrigation_routine.dart';
import 'shared_farm_workspace_repository.dart';

class FarmWorkspace {
  const FarmWorkspace({
    required this.revision,
    required this.fields,
    required this.routines,
    required this.events,
  });
  final int revision;
  final List<FarmField> fields;
  final Map<String, IrrigationRoutine> routines;
  final List<IrrigationEvent> events;
  factory FarmWorkspace.fromMap(Map<String, dynamic> map) => FarmWorkspace(
    revision: (map['revision'] as num).toInt(),
    fields: [
      for (final row in map['fields'] as List)
        FarmField(
          id: row['id'],
          name: row['name'],
          crop: row['crop'],
          areaAcres: (row['area_acres'] as num?)?.toDouble(),
        ),
    ],
    routines: {
      for (final row in map['routines'] as List)
        row['field_id'] as String: IrrigationRoutine(
          fieldId: row['field_id'],
          lastIrrigationDate: DateTime.parse(row['last_date']),
          intervalDays: row['interval_days'],
          method: row['method'],
          preferredTime: row['preferred_time'],
        ),
    },
    events: [
      for (final row in map['events'] as List)
        IrrigationEvent(
          id: row['id'],
          fieldId: row['field_id'],
          date: DateTime.parse(row['event_date']),
          time: row['event_time'],
          method: row['method'],
          status: IrrigationEventStatus.values.byName(row['status']),
        ),
    ],
  );
  Map<String, dynamic> toParameters() => {
    'expected_revision': revision,
    'fields': [
      for (final f in fields)
        {'id': f.id, 'name': f.name, 'crop': f.crop, 'area_acres': f.areaAcres},
    ],
    'routines': [
      for (final r in routines.values)
        {
          'field_id': r.fieldId,
          'last_date': _date(r.lastIrrigationDate),
          'interval_days': r.intervalDays,
          'method': r.method,
          'preferred_time': r.preferredTime,
        },
    ],
    'events': [
      for (final e in events)
        {
          'id': e.id,
          'field_id': e.fieldId,
          'event_date': _date(e.date),
          'event_time': e.time,
          'method': e.method,
          'status': e.status.name,
        },
    ],
  };
  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

class FarmWorkspaceRepository {
  /// The repository for this build: shared `farmer_fields` (Supabase uid) when
  /// USE_SHARED_DATA is on, otherwise the legacy Firebase-owned workspace.
  static FarmWorkspaceRepository forBuild() =>
      SharedFarmWorkspaceRepository.enabled
      ? SharedFarmWorkspaceRepository()
      : FarmWorkspaceRepository();

  static bool get enabled =>
      _legacyEnabled || SharedFarmWorkspaceRepository.enabled;

  static bool get _legacyEnabled =>
      SupabaseConfig.isConfigured &&
      !SupabaseConfig.useNativeAuth &&
      SupabaseConfig.useSupabaseProfiles &&
      const bool.fromEnvironment('ENABLE_FARM_PERSISTENCE');
  String get _uid {
    final user = FirebaseAuth.instance.currentUser;
    if (!_legacyEnabled || user == null || user.isAnonymous) {
      throw StateError('Farm storage unavailable');
    }
    return user.uid;
  }

  Future<FarmWorkspace> load() async {
    final uid = _uid;
    final result = await Supabase.instance.client
        .rpc('read_farmer_workspace')
        .timeout(const Duration(seconds: 20));
    if (_uid != uid) throw StateError('Account changed');
    return FarmWorkspace.fromMap(Map<String, dynamic>.from(result as Map));
  }

  Future<int> save(FarmWorkspace workspace) async {
    final uid = _uid;
    final result = await Supabase.instance.client
        .rpc('save_farmer_workspace', params: workspace.toParameters())
        .timeout(const Duration(seconds: 20));
    if (_uid != uid) throw StateError('Account changed');
    return (result as num).toInt();
  }
}
