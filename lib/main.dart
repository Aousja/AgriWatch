import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'firebase_options.dart';

import 'core/services/local_storage_service.dart';
import 'core/services/push_notification_service.dart';
import 'core/services/supabase_bridge.dart';
import 'core/design/app_design.dart';
import 'core/config/supabase_config.dart';
import 'features/Splash/splash_screen.dart';
import 'features/auth/screens/password_recovery_screen.dart';
import 'features/auth/services/supabase_account.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  await SupabaseBridge.initialize();

  if (SupabaseConfig.useNativeAuth) {
    if (FirebaseAuth.instance.currentUser != null) {
      await FirebaseAuth.instance.signOut();
    }
  } else {
    await GoogleSignIn.instance.initialize();
  }

  await LocalStorageService.init();

  await PushNotificationService.init();

  runApp(const AgriWatchApp());
}

final _messengerKey = GlobalKey<ScaffoldMessengerState>();
final _navigatorKey = GlobalKey<NavigatorState>();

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
  StreamSubscription<AuthState>? _recoverySubscription;
  bool _recoveryOpen = false;
  @override
  void initState() {
    super.initState();
    PushNotificationService.foregroundMessages.addListener(
      _showForegroundMessage,
    );
    if (SupabaseConfig.useNativeAuth && SupabaseConfig.isConfigured) {
      _recoverySubscription = SupabaseAccount.auth.onAuthStateChange.listen((
        state,
      ) {
        final owner = state.session?.user.id;
        if (state.event != AuthChangeEvent.passwordRecovery ||
            owner == null ||
            _recoveryOpen) {
          return;
        }
        _recoveryOpen = true;
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          try {
            await _navigatorKey.currentState?.push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    CompletePasswordRecoveryScreen(accountId: owner),
              ),
            );
          } finally {
            _recoveryOpen = false;
          }
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      }, onError: (Object _) {});
    }
  }

  @override
  void dispose() {
    PushNotificationService.foregroundMessages.removeListener(
      _showForegroundMessage,
    );
    _recoverySubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocalStorageService.language,
      builder: (context, language, _) => MaterialApp(
        title: 'AgriWatch',
        navigatorKey: _navigatorKey,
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
