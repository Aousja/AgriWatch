import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/supabase_config.dart';
import 'supabase_account.dart';

class FirebasePhoneVerification {
  static bool get isConfigured =>
      SupabaseConfig.phoneVerificationUrl.isNotEmpty;

  static Future<void> confirm(
    PhoneAuthCredential credential,
    String owner,
  ) async {
    final endpoint = Uri.tryParse(SupabaseConfig.phoneVerificationUrl);
    if (endpoint == null ||
        endpoint.scheme != 'https' ||
        endpoint.host.isEmpty ||
        SupabaseAccount.currentId != owner) {
      throw StateError('Phone verification unavailable.');
    }
    final firebase = FirebaseAuth.instance;
    try {
      final proof = await firebase.signInWithCredential(credential);
      final firebaseToken = await proof.user?.getIdToken();
      final session = SupabaseAccount.auth.currentSession;
      if (firebaseToken == null ||
          session == null ||
          session.user.id != owner) {
        throw StateError('Account verification expired.');
      }
      final response = await http
          .post(
            endpoint,
            headers: {
              'Authorization': 'Bearer ${session.accessToken}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'firebaseToken': firebaseToken}),
          )
          .timeout(const Duration(seconds: 25));
      if (response.statusCode != 200 || SupabaseAccount.currentId != owner) {
        throw StateError('Unable to verify phone for this account.');
      }
      await SupabaseAccount.auth.refreshSession();
    } finally {
      await firebase.signOut();
    }
  }
}
