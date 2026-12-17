import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/design/app_design.dart';
import 'supabase_account.dart';

/// Phone sign-in with Supabase Auth SMS OTP (same flow as the website's
/// `signInWithOtp({ phone })`). Requires the Phone provider to be enabled in
/// the Supabase project; until then Supabase answers with an error that is
/// shown to the farmer.
class SupabasePhoneAuth {
  const SupabasePhoneAuth._();

  /// [e164] like +923001234567. Sign-in must not silently create accounts.
  static Future<void> send(String e164, {required bool createUser}) =>
      SupabaseAccount.auth.signInWithOtp(
        phone: e164,
        shouldCreateUser: createUser,
      );

  static Future<void> verify(String e164, String code) => SupabaseAccount.auth
      .verifyOTP(type: OtpType.sms, phone: e164, token: code);

  // Supabase answers a wrong and an expired code the same way (otp_expired,
  // "Token has expired or is invalid"), so the farmer is told both.
  static bool isExpired(AuthException error) => error.code == 'otp_expired';

  static String message(AuthException error) {
    switch (error.code) {
      case 'otp_expired':
        return AppCopy.text(
          'That code is wrong or has expired. Check it, or request a new code below.',
          'یہ کوڈ غلط ہے یا ختم ہو چکا ہے۔ دوبارہ چیک کریں یا نیچے سے نیا کوڈ منگوائیں۔',
        );
      // Sign-in (shouldCreateUser: false) with a number that has no account.
      case 'otp_disabled':
      case 'user_not_found':
        return AppCopy.text(
          'No account uses this number. Please sign up first.',
          'اس نمبر سے کوئی اکاؤنٹ نہیں۔ پہلے سائن اپ کریں۔',
        );
      case 'phone_provider_disabled':
      case 'sms_send_failed':
        return AppCopy.text(
          'SMS sign-in is not available yet. Use Google or email for now.',
          'ایس ایم ایس سے لاگ ان ابھی دستیاب نہیں۔ فی الحال گوگل یا ای میل استعمال کریں۔',
        );
      case 'over_sms_send_rate_limit':
      case 'over_request_rate_limit':
        return AppCopy.text(
          'Too many codes requested. Wait a minute and try again.',
          'بہت زیادہ کوڈ منگوائے گئے۔ ایک منٹ بعد دوبارہ کوشش کریں۔',
        );
    }
    return AppCopy.text(
      'Verification failed. Please try again.',
      'تصدیق ناکام ہوئی۔ دوبارہ کوشش کریں۔',
    );
  }
}
