import 'package:flutter/material.dart';

import '../core/services/local_storage_service.dart';
import '../features/profile/services/user_profile_service.dart';
import '../features/auth/services/supabase_account.dart';
import 'api/irrigation_api.dart';
import 'ui/start_screen.dart';

/// The AI irrigation scheduler (M10) backend. Kept separate from
/// `API_BASE_URL`, which the Farming Advisory chat already uses.
const irrigationApiUrl = String.fromEnvironment(
  'IRRIGATION_API_URL',
  defaultValue: 'https://irrigation-module.vercel.app',
);

/// Opens the AI irrigation scheduler using the farmer's current session. The profile
/// district helps it place a new farm without asking.
Future<void> openIrrigationAdvisor(BuildContext context) async {
  final navigator = Navigator.of(context);
  String? district;
  final uid = SupabaseAccount.currentId;
  if (uid != null) {
    try {
      district =
          (await UserProfileService()
                  .fetchProfile(uid)
                  .timeout(const Duration(seconds: 8)))
              ?.district;
    } catch (_) {
      district = null; // GPS or the map can still place the farm.
    }
  }
  final api = IrrigationApi(
    baseUrl: irrigationApiUrl,
    firebaseKey: '',
    idTokenProvider: (forceRefresh) =>
        SupabaseAccount.accessToken(refresh: forceRefresh),
  );
  // The advisor follows the app language set in Profile settings.
  final language = LocalStorageService.language;
  await navigator.push<void>(
    MaterialPageRoute(
      builder: (_) =>
          StartScreen(api: api, language: language, profileDistrict: district),
    ),
  );
}
