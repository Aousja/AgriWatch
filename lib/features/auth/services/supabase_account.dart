import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';

class SupabaseAccount {
  static const callback = 'agriwatch://auth-callback/';

  static GoTrueClient get auth => Supabase.instance.client.auth;
  static User? get user =>
      SupabaseConfig.isConfigured ? auth.currentUser : null;
  static String? get displayName {
    final name = user?.userMetadata?['full_name'];
    return name is String ? name : null;
  }

  static String? get currentId {
    if (SupabaseConfig.useNativeAuth) {
      final account = user;
      return account?.isAnonymous == false ? account?.id : null;
    }
    final account = firebase.FirebaseAuth.instance.currentUser;
    return account?.isAnonymous == false ? account?.uid : null;
  }

  static Stream<String?> get accountChanges => SupabaseConfig.useNativeAuth
      ? auth.onAuthStateChange.map((change) => change.session?.user.id)
      : firebase.FirebaseAuth.instance.idTokenChanges().map(
          (user) => user?.uid,
        );

  static String? get redirect => kIsWeb ? null : callback;

  static Future<String> accessToken({bool refresh = false}) async {
    if (SupabaseConfig.useNativeAuth) {
      final session = auth.currentSession;
      if (session == null) return '';
      return refresh
          ? (await auth.refreshSession()).session?.accessToken ?? ''
          : session.accessToken;
    }
    return await firebase.FirebaseAuth.instance.currentUser?.getIdToken(
          refresh,
        ) ??
        '';
  }
}
