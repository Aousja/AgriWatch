import 'package:flutter/material.dart';
import '../../../core/design/app_design.dart';
import '../../../core/services/push_notification_service.dart';
import '../services/firebase_auth_service.dart';
import '../../../core/config/supabase_config.dart';
import '../services/supabase_account.dart';
import '../screens/phone_screen.dart';

bool _signOutInProgress = false;

Future<void> signOutToAuthentication(
  BuildContext context, {
  Future<void> Function()? signOut,
}) async {
  // Auth listeners can unmount the profile while Firebase signs out.
  final navigator = Navigator.of(context, rootNavigator: true);
  if (!await confirmSignOut(context, signOut: signOut) || !navigator.mounted) {
    return;
  }
  navigator.pushAndRemoveUntil<void>(
    MaterialPageRoute(builder: (_) => const PhoneScreen(mode: 'signIn')),
    (_) => false,
  );
}

Future<bool> confirmSignOut(
  BuildContext context, {
  Future<void> Function()? signOut,
}) async {
  if (_signOutInProgress) return false;
  _signOutInProgress = true;
  try {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          AppCopy.text('Sign out of AgriWatch?', 'ایگری واچ سے سائن آؤٹ کریں؟'),
        ),
        content: Text(
          AppCopy.text(
            'Unsaved field and watering changes will be lost. Your saved account records remain.',
            'کھیت اور آبپاشی کی غیر محفوظ تبدیلیاں ختم ہو جائیں گی۔ اکاؤنٹ میں محفوظ ریکارڈ برقرار رہے گا۔',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppCopy.text('Cancel', 'منسوخ کریں')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppCopy.text('Sign out', 'سائن آؤٹ')),
          ),
        ],
      ),
    );
    if (accepted != true || !context.mounted) return false;
    // Stop this account's district alerts reaching the next user.
    if (PushNotificationService.enabled.value) {
      await PushNotificationService.disable();
    }
    await (signOut ??
        (SupabaseConfig.useNativeAuth
            ? SupabaseAccount.auth.signOut
            : FirebaseAuthService.instance.signOut))();
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppCopy.text(
              'Sign out could not be completed. Please retry.',
              'سائن آؤٹ مکمل نہیں ہو سکا۔ دوبارہ کوشش کریں۔',
            ),
          ),
        ),
      );
    }
    return false;
  } finally {
    _signOutInProgress = false;
  }
}
