import 'dart:convert';

import 'package:agriwatch/features/profile/repositories/shared_profile_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'native accounts read their website role profile without granting pending PDMA access',
    () async {
      const userId = '5d15afc7-76d9-4335-8864-74d76b430f00';
      final expiresAt = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
      final claims = base64Url.encode(
        utf8.encode(jsonEncode({'exp': expiresAt})),
      );
      var profileReads = 0;

      final client = SupabaseClient(
        'https://example.supabase.co',
        'project-public-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          Object response;
          if (request.url.path == '/auth/v1/token') {
            response = {
              'access_token': 'e30.$claims.signature',
              'refresh_token': 'signed-in-session',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': userId,
                'aud': 'authenticated',
                'email': 'farmer@example.test',
                'created_at': '2026-01-01T00:00:00Z',
                'is_anonymous': false,
              },
            };
          } else {
            profileReads++;
            expect(request.url.path, '/rest/v1/website_signup_requests');
            expect(request.url.queryParameters['user_id'], 'eq.$userId');
            expect(
              request.headers['authorization'],
              'Bearer e30.$claims.signature',
            );
            response = [
              {
                'full_name': 'Pending Officer',
                'role': 'pdma',
                'status': 'pending',
              },
              {
                'full_name': 'Shared Farmer',
                'role': 'farmer',
                'status': 'approved',
              },
            ];
          }
          return http.Response(
            jsonEncode(response),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);

      await client.auth.signInWithPassword(
        email: 'farmer@example.test',
        password: 'test-password',
      );
      final repository = SharedProfileRepository(client: client);
      final profile = await repository.fetch(userId);
      expect(profile?.uid, userId);
      expect(profile?.name, 'Shared Farmer');
      expect(profile?.role, 'farmer');
      expect(profile?.accessGranted, isFalse);
      await expectLater(repository.fetch('another-account'), throwsStateError);
      expect(profileReads, 1);
    },
  );
}
