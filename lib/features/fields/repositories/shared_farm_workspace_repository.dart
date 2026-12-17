import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../auth/services/supabase_account.dart';
import 'farm_workspace_repository.dart';

typedef FarmRpc =
    Future<dynamic> Function(String function, Map<String, dynamic> params);

/// Fields in the shared table `public.farmer_fields` (same rows the website
/// shows), owned by the Supabase user (`auth.uid()`).
///
/// Irrigation data belongs to the Irrigation Agent API, so the manual watering
/// routines and events of this screen stay on this phone, per account, until
/// the farmer moves to the agent. Enabled with
/// `USE_NATIVE_SUPABASE_AUTH=true` and `USE_SHARED_DATA=true`.
class SharedFarmWorkspaceRepository extends FarmWorkspaceRepository {
  SharedFarmWorkspaceRepository({FarmRpc? rpc, String? Function()? accountId})
    : _rpc = rpc ?? _supabaseRpc,
      _accountId = accountId ?? (() => SupabaseAccount.currentId);

  final FarmRpc _rpc;
  final String? Function() _accountId;

  static bool get enabled =>
      SupabaseConfig.isConfigured &&
      SupabaseConfig.useNativeAuth &&
      SupabaseConfig.useSharedData;

  static Future<dynamic> _supabaseRpc(
    String function,
    Map<String, dynamic> params,
  ) => Supabase.instance.client
      .rpc(function, params: params)
      .timeout(const Duration(seconds: 20));

  static String localKey(String account) => 'farm_local_irrigation_$account';

  String _account() {
    final id = _accountId();
    if (id == null || id.isEmpty) throw StateError('Farm storage unavailable');
    return id;
  }

  @override
  Future<FarmWorkspace> load() async {
    final account = _account();
    final remote = Map<String, dynamic>.from(
      await _rpc('read_my_farm_fields_v1', const {}) as Map,
    );
    if (_accountId() != account) throw StateError('Account changed');
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(localKey(account));
    final local = raw == null
        ? const <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    final fieldIds = {
      for (final f in remote['fields'] as List) (f as Map)['id'] as String,
    };
    return FarmWorkspace.fromMap({
      'revision': remote['revision'],
      'fields': remote['fields'],
      // Drop local watering data for fields deleted elsewhere (e.g. the website).
      'routines': [
        for (final r in (local['routines'] as List? ?? const []))
          if (fieldIds.contains((r as Map)['field_id'])) r,
      ],
      'events': [
        for (final e in (local['events'] as List? ?? const []))
          if (fieldIds.contains((e as Map)['field_id'])) e,
      ],
    });
  }

  @override
  Future<int> save(FarmWorkspace workspace) async {
    final account = _account();
    final params = workspace.toParameters();
    final revision = await _rpc('save_my_farm_fields_v1', {
      'expected_revision': workspace.revision,
      'fields': params['fields'],
    });
    if (_accountId() != account) throw StateError('Account changed');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      localKey(account),
      jsonEncode({'routines': params['routines'], 'events': params['events']}),
    );
    return (revision as num).toInt();
  }
}
