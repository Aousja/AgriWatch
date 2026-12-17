import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/design/app_design.dart';
import '../../../core/services/push_notification_service.dart';
import '../services/user_profile_service.dart';

/// Lets the user turn live (push) notifications on or off. When on, alerts
/// arrive in the phone's notification tray even while the app is closed.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.profileService});

  final UserProfileService? profileService;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _busy = false;
  String? _message;

  Future<void> _toggle(bool on) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    PushResult result;
    if (on) {
      String? district, role;
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        try {
          final profile = await (widget.profileService ?? UserProfileService())
              .fetchProfile(uid)
              .timeout(const Duration(seconds: 8));
          district = profile?.district;
          role = profile?.role;
        } catch (_) {
          // Still subscribe to alerts for everyone.
        }
      }
      result = await PushNotificationService.enable(
        district: district,
        role: role,
      );
    } else {
      result = await PushNotificationService.disable();
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = switch (result) {
        PushResult.enabled => AppCopy.text(
          'Live notifications are on.',
          'براہ راست اطلاعات آن ہیں۔',
        ),
        PushResult.disabled => AppCopy.text(
          'Live notifications are off. You will not receive alerts on this phone.',
          'براہ راست اطلاعات بند ہیں۔ اس فون پر انتباہات نہیں آئیں گے۔',
        ),
        PushResult.permissionDenied => AppCopy.text(
          'Notifications are blocked for AgriWatch. Allow them in your phone settings, then try again.',
          'ایگری واچ کی اطلاعات بند ہیں۔ فون کی ترتیبات میں اجازت دیں اور دوبارہ کوشش کریں۔',
        ),
        PushResult.unsupported => AppCopy.text(
          'Live notifications work on the Android and iPhone apps.',
          'براہ راست اطلاعات اینڈرائیڈ اور آئی فون ایپ پر کام کرتی ہیں۔',
        ),
        PushResult.failed => AppCopy.text(
          'Could not change notifications. Check your connection and try again.',
          'اطلاعات تبدیل نہیں ہو سکیں۔ انٹرنیٹ چیک کریں اور دوبارہ کوشش کریں۔',
        ),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final supported = PushNotificationService.supported;
    return Scaffold(
      appBar: AppBar(title: Text(AppCopy.text('Notifications', 'اطلاعات'))),
      body: ListView(
        padding: AppDesign.pagePadding.copyWith(top: 12, bottom: 28),
        children: [
          Card(
            child: ValueListenableBuilder<bool>(
              valueListenable: PushNotificationService.enabled,
              builder: (context, on, _) => SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                value: on,
                onChanged: _busy || !supported ? null : _toggle,
                title: Text(
                  AppCopy.text('Live notifications', 'براہ راست اطلاعات'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    AppCopy.text(
                      'Get drought alerts for your district and AgriWatch announcements, even when the app is closed.',
                      'اپنے ضلع کے خشک سالی کے انتباہات اور ایگری واچ کے اعلانات حاصل کریں، چاہے ایپ بند ہو۔',
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(),
            ),
          if (_message != null || !supported)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
              child: Text(
                _message ??
                    AppCopy.text(
                      'Live notifications work on the Android and iPhone apps.',
                      'براہ راست اطلاعات اینڈرائیڈ اور آئی فون ایپ پر کام کرتی ہیں۔',
                    ),
                style: const TextStyle(color: AppDesign.muted, height: 1.45),
              ),
            ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                AppCopy.text(
                  'Alerts are sent only when AgriWatch publishes them. Not receiving an alert does not mean there is no local risk. You can turn this off at any time.',
                  'انتباہات صرف اس وقت بھیجے جاتے ہیں جب ایگری واچ انہیں جاری کرے۔ انتباہ نہ آنے کا مطلب خطرہ نہ ہونا نہیں۔ آپ اسے کسی بھی وقت بند کر سکتے ہیں۔',
                ),
                style: const TextStyle(color: AppDesign.muted, height: 1.45),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
