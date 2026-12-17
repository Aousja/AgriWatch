import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../irrigation/api/locations.dart';

enum PushResult { enabled, disabled, permissionDenied, unsupported, failed }

/// Live (push) notifications through Firebase Cloud Messaging.
///
/// When on, this phone subscribes to AgriWatch topics: one for everyone,
/// one for the user's district and one for their role. Messages sent to
/// those topics appear in the system tray even when the app is closed.
/// When off, the topics are dropped and the device token is deleted, so no
/// push message can reach the phone.
class PushNotificationService {
  PushNotificationService._();

  static const _enabledKey = 'push_notifications_enabled';
  static const _topicsKey = 'push_notification_topics';
  static const allUsersTopic = 'agriwatch_alerts';

  static final enabled = ValueNotifier<bool>(false);

  /// Foreground messages (Android does not show them itself while the app
  /// is open); the app shell displays these.
  static final foregroundMessages = ValueNotifier<RemoteMessage?>(null);

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    enabled.value = supported && (prefs.getBool(_enabledKey) ?? false);
    if (!supported) return;
    FirebaseMessaging.onMessage.listen((m) => foregroundMessages.value = m);
  }

  /// Topic names allow only letters, digits and `-_.~%`.
  static String _slug(String value) => value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');

  /// District topics use the drought pipeline's id (`district_dist_pk501`),
  /// which is what the server sends to, so spelling differences between the
  /// app and the pipeline cannot stop an alert. [districtIds] is empty when
  /// the district could not be matched; the name is then kept as a fallback.
  static List<String> topicsFor({
    String? district,
    String? role,
    List<String> districtIds = const [],
  }) => [
    allUsersTopic,
    for (final id in districtIds)
      if (_slug(id).isNotEmpty) 'district_${_slug(id)}',
    if (districtIds.isEmpty && district != null && _slug(district).isNotEmpty)
      'district_${_slug(district)}',
    if (role != null && _slug(role).isNotEmpty) 'role_${_slug(role)}',
  ];

  static Future<List<String>> _districtIds(String? district) async {
    if (district == null || district.trim().isEmpty) return const [];
    try {
      final catalog = await DistrictCatalog.load();
      return [for (final d in catalog.allByName(district)) d.id];
    } catch (_) {
      return const [];
    }
  }

  static Future<PushResult> enable({String? district, String? role}) async {
    if (!supported) return PushResult.unsupported;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return PushResult.permissionDenied;
      }
      await messaging.setAutoInitEnabled(true);
      final prefs = await SharedPreferences.getInstance();
      final topics = topicsFor(
        district: district,
        role: role,
        districtIds: await _districtIds(district),
      );
      // Drop topics from an earlier district or role before adding new ones.
      for (final old in prefs.getStringList(_topicsKey) ?? const <String>[]) {
        if (!topics.contains(old)) await messaging.unsubscribeFromTopic(old);
      }
      for (final topic in topics) {
        await messaging.subscribeToTopic(topic);
      }
      await prefs.setStringList(_topicsKey, topics);
      await prefs.setBool(_enabledKey, true);
      enabled.value = true;
      return PushResult.enabled;
    } catch (e) {
      if (kDebugMode) debugPrint('Push enable failed: $e');
      return PushResult.failed;
    }
  }

  static Future<PushResult> disable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, false);
    enabled.value = false;
    if (!supported) return PushResult.disabled;
    try {
      final messaging = FirebaseMessaging.instance;
      for (final topic in prefs.getStringList(_topicsKey) ?? const <String>[]) {
        await messaging.unsubscribeFromTopic(topic);
      }
      await prefs.remove(_topicsKey);
      await messaging.setAutoInitEnabled(false);
      await messaging.deleteToken();
      return PushResult.disabled;
    } catch (e) {
      // The preference is already off; delivery stops once the token is
      // deleted on the next successful attempt.
      if (kDebugMode) debugPrint('Push disable failed: $e');
      return PushResult.failed;
    }
  }
}
