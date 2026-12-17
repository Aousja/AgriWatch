import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';

class SharedProfileRepository {
  SharedProfileRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  SupabaseQueryBuilder get _profiles => _client.from('website_signup_requests');

  User _requireOwner(String accountId) {
    final user = _client.auth.currentUser;
    if (user == null || user.id != accountId || user.isAnonymous) {
      throw StateError('Sign in to manage your profile.');
    }
    return user;
  }

  Future<Map<String, dynamic>?> _loadRow(String accountId) async {
    final rows = await _profiles
        .select('full_name,role,status,district,phone,submitted_at')
        .eq('user_id', accountId)
        .inFilter('role', ['farmer', 'public', 'pdma']);
    _requireOwner(accountId);
    for (final role in ['pdma', 'farmer', 'public']) {
      for (final row in rows) {
        if (row['role'] == role &&
            (role != 'pdma' || row['status'] == 'approved')) {
          return row;
        }
      }
    }
    return null;
  }

  Future<UserProfile?> fetch(String accountId) async {
    final user = _requireOwner(accountId);
    final row = await _loadRow(accountId);
    if (row == null) return null;
    final officer = row['role'] == 'pdma';
    final avatarUrl = user.userMetadata?['avatar_url'];
    return UserProfile(
      uid: accountId,
      name: row['full_name'] as String,
      email: user.email,
      phoneNumber: row['phone'] as String? ?? user.phone,
      photoUrl: avatarUrl is String ? avatarUrl : null,
      district: row['district'] as String?,
      role: officer
          ? 'pdma_officer'
          : row['role'] == 'farmer'
          ? 'farmer'
          : 'citizen',
      accessGranted: officer,
      createdAt: DateTime.tryParse(row['submitted_at']?.toString() ?? ''),
    );
  }

  Future<void> create(UserProfile profile) async {
    final user = _requireOwner(profile.uid);
    final role = profile.role == 'farmer' ? 'farmer' : 'public';
    await _profiles.upsert(
      {
        'user_id': user.id,
        'role': role,
        'status': role == 'public' ? 'approved' : 'pending',
        'email': user.email,
        'full_name': profile.name,
        'district': profile.district,
        'phone': user.phone?.isNotEmpty == true ? user.phone : null,
        'documents': <Object>[],
      },
      onConflict: 'user_id,role',
      ignoreDuplicates: true,
    );
    _requireOwner(profile.uid);
  }

  Future<void> update(String accountId, Map<String, dynamic> data) async {
    _requireOwner(accountId);
    final row = await _loadRow(accountId);
    if (row == null) throw StateError('Profile unavailable.');
    final changes = <String, dynamic>{
      if (data.containsKey('name')) 'full_name': data['name'],
      if (data.containsKey('district')) 'district': data['district'],
      if (data.containsKey('phoneNumber')) 'phone': data['phoneNumber'],
    };
    if (changes.isEmpty) return;
    final saved = await _profiles
        .update(changes)
        .eq('user_id', accountId)
        .eq('role', row['role'] as String)
        .select('user_id')
        .maybeSingle();
    _requireOwner(accountId);
    if (saved == null) throw StateError('Profile update unavailable.');
  }
}
