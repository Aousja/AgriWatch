import 'package:supabase_flutter/supabase_flutter.dart';

class AuthorityMembership {
  const AuthorityMembership({
    required this.id,
    required this.organization,
    required this.jurisdiction,
    required this.designation,
    required this.capabilities,
  });
  final String id, organization, jurisdiction, designation;
  final Set<String> capabilities;
  factory AuthorityMembership.fromJson(Map<String, dynamic> row) =>
      AuthorityMembership(
        id: row['id'] as String,
        organization: row['organization'] as String,
        jurisdiction: row['jurisdiction'] as String,
        designation: row['designation'] as String? ?? '',
        capabilities: (row['capabilities'] as List? ?? [])
            .cast<String>()
            .toSet(),
      );
}

abstract class AuthorityRepository {
  Future<List<AuthorityMembership>> memberships();
  Future<List<Map<String, dynamic>>> cases(String membership);
  Future<List<Map<String, dynamic>>> notifications(String membership);
  Future<List<Map<String, dynamic>>> destinations(
    String membership,
    String caseId,
    String action,
  );
  Future<void> act({
    required String membership,
    required String caseId,
    required int revision,
    required String action,
    required String message,
    required String requestId,
    String? destination,
  });
}

class SupabaseAuthorityRepository implements AuthorityRepository {
  SupabaseAuthorityRepository({SupabaseClient? client}) : _override = client;
  final SupabaseClient? _override;
  SupabaseClient get _client => _override ?? Supabase.instance.client;
  @override
  Future<List<AuthorityMembership>> memberships() async {
    final result = await _client.rpc('aw_workspace_v1') as Map<String, dynamic>;
    return (result['memberships'] as List)
        .map(
          (row) => AuthorityMembership.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList();
  }

  Future<List<Map<String, dynamic>>> _rows(
    String rpc,
    Map<String, dynamic> args,
  ) async => (await _client.rpc(rpc, params: args) as List)
      .map((row) => Map<String, dynamic>.from(row as Map))
      .toList();
  @override
  Future<List<Map<String, dynamic>>> cases(String membership) =>
      _rows('aw_cases_v1', {'member_id': membership});
  @override
  Future<List<Map<String, dynamic>>> notifications(String membership) =>
      _rows('aw_notifications_v1', {'member_id': membership});
  @override
  Future<List<Map<String, dynamic>>> destinations(
    String membership,
    String caseId,
    String action,
  ) => _rows('aw_case_destinations_v1', {
    'member_id': membership,
    'case_id': caseId,
    'action': action,
  });
  @override
  Future<void> act({
    required String membership,
    required String caseId,
    required int revision,
    required String action,
    required String message,
    required String requestId,
    String? destination,
  }) async {
    await _client.rpc(
      'aw_case_action_v1',
      params: {
        'member_id': membership,
        'case_id': caseId,
        'expected_revision': revision,
        'action': action,
        'message': message,
        'request_id': requestId,
        'destination': destination,
      },
    );
  }
}

// Visibility is convenience only. The RPC independently checks live permissions,
// assignment, state and revision on every mutation.
Map<String, String> authorityActions(
  AuthorityMembership membership,
  Map<String, dynamic> report,
) {
  final state = report['status'];
  final assigned = report['assigned'] == true;
  final caps = membership.capabilities;
  return {
    if (assigned && state == 'Assigned' && caps.contains('case.review'))
      'review': 'Start review',
    if (assigned &&
        [
          'Under review',
          'In progress',
          'More information required',
        ].contains(state) &&
        caps.contains('case.respond'))
      'respond': 'Respond',
    if (assigned &&
        ['Under review', 'In progress'].contains(state) &&
        caps.contains('case.respond'))
      'request_information': 'Request information',
    if (assigned &&
        ['Under review', 'In progress'].contains(state) &&
        caps.contains('case.resolve'))
      'resolve': 'Resolve',
    if (assigned && state == 'Resolved' && caps.contains('case.close'))
      'close': 'Close',
    if (assigned &&
        !['Resolved', 'Closed'].contains(state) &&
        caps.contains('case.refer'))
      'refer': 'Refer',
    if (assigned &&
        !['Resolved', 'Closed'].contains(state) &&
        caps.contains('case.escalate'))
      'escalate': 'Escalate',
    if (report['transfer_to_me'] == true && caps.contains('case.review')) ...{
      'accept_transfer': 'Accept transfer',
      'decline_transfer': 'Decline transfer',
    },
    if (state == 'Pending assignment' && caps.contains('case.route'))
      'assign': 'Assign',
  };
}
