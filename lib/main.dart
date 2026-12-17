import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'firebase_options.dart';

import 'core/services/local_storage_service.dart';
import 'core/services/push_notification_service.dart';
import 'core/services/supabase_bridge.dart';
import 'core/design/app_design.dart';
import 'features/Splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await SupabaseBridge.initialize();

  await GoogleSignIn.instance.initialize();

  await LocalStorageService.init();

  await PushNotificationService.init();

  runApp(const AgriWatchApp());
}

final _messengerKey = GlobalKey<ScaffoldMessengerState>();

/// Android shows push notifications itself only while the app is in the
/// background; while it is open, show them as a banner instead.
void _showForegroundMessage() {
  final message = PushNotificationService.foregroundMessages.value;
  final notification = message?.notification;
  if (notification == null) return;
  _messengerKey.currentState?.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 6),
      content: Text(
        [
          notification.title,
          notification.body,
        ].whereType<String>().where((t) => t.isNotEmpty).join('\n'),
      ),
    ),
  );
}

class AgriWatchApp extends StatefulWidget {
  const AgriWatchApp({super.key});

  @override
  State<AgriWatchApp> createState() => _AgriWatchAppState();
}

class _AgriWatchAppState extends State<AgriWatchApp> {
  @override
  void initState() {
    super.initState();
    PushNotificationService.foregroundMessages.addListener(
      _showForegroundMessage,
    );
  }

  @override
  void dispose() {
    PushNotificationService.foregroundMessages.removeListener(
      _showForegroundMessage,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocalStorageService.language,
      builder: (context, language, _) => MaterialApp(
        title: 'AgriWatch',
        scaffoldMessengerKey: _messengerKey,
        debugShowCheckedModeBanner: false,
        theme: AppDesign.theme(),
        locale: Locale(language),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('en'), Locale('ur')],
        // The app's text size setting scales every screen, on top of the
        // phone's own font size, capped so layouts stay usable.
        builder: (context, child) => ValueListenableBuilder<int>(
          valueListenable: LocalStorageService.textSize,
          builder: (context, level, _) {
            final media = MediaQuery.of(context);
            final scale =
                (media.textScaler.scale(1) *
                        LocalStorageService.textScaleFor(level))
                    .clamp(0.8, 2.0);
            return MediaQuery(
              data: media.copyWith(textScaler: TextScaler.linear(scale)),
              child: child ?? const SizedBox.shrink(),
            );
          },
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
