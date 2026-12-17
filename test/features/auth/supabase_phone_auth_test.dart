import 'package:agriwatch/core/services/local_storage_service.dart';
import 'package:agriwatch/features/auth/services/supabase_phone_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    await LocalStorageService.init();
  });

  test('wrong or expired Supabase OTP offers a new code', () {
    const error = AuthException(
      'Token has expired or is invalid',
      code: 'otp_expired',
    );
    expect(SupabasePhoneAuth.isExpired(error), isTrue);
    expect(SupabasePhoneAuth.message(error), contains('wrong or has expired'));
  });

  test('sign-in with an unknown number asks to sign up first', () {
    const error = AuthException(
      'Signups not allowed for otp',
      code: 'otp_disabled',
    );
    expect(SupabasePhoneAuth.isExpired(error), isFalse);
    expect(SupabasePhoneAuth.message(error), contains('sign up first'));
  });

  test('disabled phone provider points farmers to Google or email', () {
    const error = AuthException(
      'Unsupported phone provider',
      code: 'phone_provider_disabled',
    );
    expect(SupabasePhoneAuth.message(error), contains('Google or email'));
  });

  test('Urdu copy follows the app language', () async {
    SharedPreferences.setMockInitialValues({'language': 'ur'});
    await LocalStorageService.init();
    const error = AuthException('x', code: 'over_sms_send_rate_limit');
    expect(SupabasePhoneAuth.message(error), contains('ایک منٹ'));
  });
}
