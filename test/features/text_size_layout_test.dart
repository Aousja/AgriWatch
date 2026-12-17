import 'dart:convert';

import 'package:agriwatch/core/design/app_design.dart';
import 'package:agriwatch/core/services/local_storage_service.dart';
import 'package:agriwatch/features/alerts/alerts_screen.dart';
import 'package:agriwatch/features/profile/models/user_profile.dart';
import 'package:agriwatch/features/profile/screens/app_information_screen.dart';
import 'package:agriwatch/features/profile/screens/notifications_screen.dart';
import 'package:agriwatch/features/profile/screens/settings_screen.dart';
import 'package:agriwatch/features/profile/screens/text_size_screen.dart';
import 'package:agriwatch/features/shell/app_shell.dart';
import 'package:agriwatch/irrigation/api/irrigation_api.dart';
import 'package:agriwatch/irrigation/api/models.dart';
import 'package:agriwatch/irrigation/ui/farm_form_screen.dart';
import 'package:agriwatch/irrigation/ui/home_screen.dart' as irrigation;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Renders the main screens at the smallest and largest text sizes, in
/// English and Urdu, on a common 360 x 760 phone, and fails on any
/// "RenderFlex overflowed" error. Other errors (no Firebase in tests) are
/// ignored: this test is only about layout.
void main() {
  const farmer = UserProfile(
    uid: 'farmer-1',
    name: 'Muhammad Waleed Qamar',
    role: 'farmer',
    district: 'Faisalabad',
  );
  const citizen = UserProfile(
    uid: 'citizen-1',
    name: 'Citizen Example',
    role: 'citizen',
    district: 'Dera Ismail Khan',
  );

  final farm = Farm.fromJson({
    'id': 'farm-1',
    'district': 'Faisalabad',
    'latitude': 31.42,
    'longitude': 73.08,
    'crop': 'wheat',
    'sowing_date': '2026-11-15',
    'soil_texture': 'sandy_loam',
    'water_source': 'canal_and_tubewell',
    'canal_turn_weekday': 3,
    'area_acres': 12.5,
    'tubewell_discharge_lps': 28.0,
    'language': 'ur',
  });

  Map<String, dynamic> day(int i, String action) => {
    'date': '2026-12-${(16 + i).toString().padLeft(2, '0')}',
    'weekday': 'Wednesday',
    'confidence': i < 3 ? 'firm' : 'outlook',
    'stage': 'development',
    'action': action,
    'reason': 'Soil water is below the allowed depletion.',
    'et0_mm': 2.84,
    'etc_mm': 2.13,
    'rain_mm': i == 2 ? 4.2 : 0.0,
    'depletion_end_mm': 41.0,
    'raw_mm': 38.0,
    'canal_turn_today': i == 1,
    'days_until_irrigation_needed': 3,
    'amounts': action == 'irrigate'
        ? {
            'net_mm': 45.0,
            'gross_mm': 75.0,
            'gross_inches': 2.95,
            'volume_m3_total': 3794.0,
            'tubewell_hours': 37.6,
          }
        : null,
  };

  final irrigationApi = IrrigationApi(
    baseUrl: 'https://irrigation.test',
    idTokenProvider: (_) async => 'test-token',
    client: MockClient((request) async {
      if (request.url.path.endsWith('/plan')) {
        return http.Response(
          jsonEncode({
            'soil': {
              'basis': 'model',
              'confidence': 'low',
              'ask_farmer_last_irrigation_date': true,
            },
            'plan': [
              day(0, 'stress_warning'),
              day(1, 'wait_for_canal'),
              day(2, 'reduce'),
              day(3, 'irrigate'),
              day(4, 'skip'),
              day(5, 'skip'),
              day(6, 'irrigate'),
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('[]', 200);
    }),
  );

  final screens = <String, Widget Function()>{
    'farmer Home': () => AppShell(profileLoader: (_) async => farmer),
    'citizen Home': () => AppShell(profileLoader: (_) async => citizen),
    'Alerts': () => const AlertsScreen(),
    'Settings': () => const SettingsScreen(),
    'Text size': () => const TextSizeScreen(),
    'Notifications': () => const NotificationsScreen(),
    'Help': () => const AppInformationScreen(section: AppInformation.help),
    'Irrigation farm form': () => FarmFormScreen(
      api: irrigationApi,
      language: ValueNotifier(LocalStorageService.getLanguage()),
      farm: farm,
    ),
    'Irrigation plan': () => irrigation.HomeScreen(
      api: irrigationApi,
      farm: farm,
      language: ValueNotifier(LocalStorageService.getLanguage()),
      autoCreated: true,
    ),
  };

  for (final language in ['en', 'ur']) {
    for (final level in [1, 5]) {
      for (final entry in screens.entries) {
        testWidgets('${entry.key} fits at text size $level ($language)', (
          tester,
        ) async {
          SharedPreferences.setMockInitialValues({
            'language': language,
            'text_size': level,
          });
          await LocalStorageService.init();
          tester.view.physicalSize = const Size(360, 760);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          final overflows = <String>[];
          final previous = FlutterError.onError;
          FlutterError.onError = (details) {
            final text = details.exceptionAsString();
            if (text.contains('overflowed')) overflows.add(text);
          };
          addTearDown(() => FlutterError.onError = previous);

          await tester.pumpWidget(
            MaterialApp(
              theme: AppDesign.theme(),
              locale: Locale(language),
              supportedLocales: const [Locale('en'), Locale('ur')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(
                    LocalStorageService.textScaleFor(level),
                  ),
                ),
                child: child!,
              ),
              home: entry.value(),
            ),
          );
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 250));
          }
          // Scroll through every scrollable to lay out the whole screen.
          for (final scrollable in find.byType(Scrollable).evaluate()) {
            final state =
                (scrollable as StatefulElement).state as ScrollableState;
            if (state.position.axis != Axis.vertical) continue;
            while (state.position.pixels < state.position.maxScrollExtent) {
              state.position.jumpTo(
                (state.position.pixels + 300).clamp(
                  0,
                  state.position.maxScrollExtent,
                ),
              );
              await tester.pump();
            }
          }
          tester.takeException();
          expect(overflows, isEmpty, reason: overflows.join('\n---\n'));
        });
      }
    }
  }
}
