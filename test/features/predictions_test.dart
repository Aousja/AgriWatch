import 'dart:convert';

import 'package:agriwatch/core/services/local_storage_service.dart';
import 'package:agriwatch/features/explore/models/explore_geography.dart';
import 'package:agriwatch/features/predictions/district_locator_map.dart';
import 'package:agriwatch/features/predictions/predictions_api.dart';
import 'package:agriwatch/features/predictions/predictions_screens.dart';
import 'package:agriwatch/features/profile/models/user_profile.dart';
import 'package:agriwatch/irrigation/api/locations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> prediction(
  String district,
  String province,
  double pct,
  String risk,
) => {
  'success': true,
  'district': district,
  'province': province,
  'drought_probability': pct / 100,
  'drought_probability_percent': pct,
  'predicted_drought': pct >= 19 ? 1 : 0,
  'prediction_status': pct >= 19 ? 'Drought Warning' : 'No Drought',
  'risk_level': risk,
  'data_date': '2026-08-01',
  'prediction_for_date': '2026-09-01',
  'environmental_data': {
    'rainfall_mm': 9.6,
    'rainfall_3month': 27.1,
    'spi3': -1.48,
    'spi_status': 'Moderate Drought',
    'soil_moisture': 0.13,
    'ndvi': 0.24,
    'temperature_c': 33.9,
  },
};

ExploreBoundary box(String name, double x) => ExploreBoundary(
  id: name,
  name: name,
  province: null,
  pathData: 'M$x,0L${x + 40},0L${x + 40},40L$x,40Z',
  center: Offset(x + 20, 20),
  bounds: Rect.fromLTWH(x, 0, 40, 40),
);

final testMap = ExploreGeography(
  boundaryYear: '2019',
  source: 'test',
  license: 'test',
  note: 'test',
  provinces: [box('Sindh', 0)],
  districts: [
    box('Kashmore', 0),
    box('Vihari', 50),
    box('Azad Kashmir', 100),
    box('Mirpurkhas', 150),
  ],
);

Future<ExploreGeography> loadTestMap() async => testMap;

DroughtApi fakeApi() => DroughtApi(
  baseUrl: 'https://drought.test',
  client: MockClient((request) async {
    final path = request.url.path;
    Object body;
    if (path.startsWith('/predict-district/')) {
      body = prediction(
        Uri.decodeComponent(path.split('/').last),
        'Sindh',
        90.05,
        'Severe',
      );
    } else if (path.startsWith('/district-history/')) {
      body = {
        'success': true,
        'history': [
          {
            'prediction_for_date': '2026-08-01',
            'drought_probability_percent': 70.0,
            'risk_level': 'High',
          },
        ],
      };
    } else if (path == '/compare-districts') {
      body = {
        'success': true,
        'districts': [
          prediction('Faisalabad', 'Punjab', 2.4, 'Low'),
          prediction('Kashmore', 'Sindh', 90.05, 'Severe'),
          prediction('Thar', 'Sindh', 45, 'Moderate'),
        ],
      };
    } else if (path == '/districts') {
      body = {
        'success': true,
        'districts': [
          {'district': 'Kashmore', 'province': 'Sindh'},
        ],
      };
    } else {
      return http.Response('{"detail":"Not found"}', 404);
    }
    return http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json'},
    );
  }),
);

Future<void> setLanguage(String language) async {
  SharedPreferences.setMockInitialValues({'language': language});
  await LocalStorageService.init();
}

Widget app(Widget child, {String language = 'en'}) => MaterialApp(
  locale: Locale(language),
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  supportedLocales: const [Locale('en'), Locale('ur')],
  home: child,
);

void main() {
  test('crop guidance uses the website thresholds', () async {
    await setLanguage('en');
    final p = DroughtPrediction.fromJson(
      prediction('Kashmore', 'Sindh', 90, 'Severe'),
    );
    final tips = cropGuidance(p, urdu: false);
    expect(tips, hasLength(4));
    expect(tips[0], contains('elevated'));
    expect(tips[1], contains('low (13.0%)'));
    expect(tips[2], contains('low (9.6 mm)'));
    expect(tips[3], contains('vegetation stress'));
    final low = DroughtPrediction.fromJson({
      ...prediction('Faisalabad', 'Punjab', 2.4, 'Low'),
      'environmental_data': {
        'soil_moisture': 0.3,
        'rainfall_mm': 80,
        'ndvi': 0.4,
      },
    });
    expect(cropGuidance(low, urdu: false)[0], contains('relatively low'));
    expect(cropGuidance(low, urdu: true)[0], contains('خطرہ کم'));
  });

  test('API errors become a readable failure', () async {
    await expectLater(fakeApi().predict('Nowhere-Missing'), completes);
    final broken = DroughtApi(
      baseUrl: 'https://x.test',
      client: MockClient(
        (_) async => http.Response('{"detail":"District not found"}', 404),
      ),
    );
    await expectLater(
      broken.predict('Atlantis'),
      throwsA(
        isA<PredictionFailure>().having(
          (e) => e.message,
          'message',
          'District not found',
        ),
      ),
    );
  });

  testWidgets('drought prediction shows chance, risk and history', (
    tester,
  ) async {
    await setLanguage('en');
    await tester.pumpWidget(
      app(
        DroughtPredictionScreen(
          api: fakeApi(),
          initialDistrict: 'Kashmore',
          geographyLoader: loadTestMap,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('90%'), findsOneWidget);
    expect(find.text('Severe'), findsOneWidget);
    expect(find.text('Drought warning for this district.'), findsOneWidget);
    expect(find.text('Past predictions'), findsOneWidget);
    expect(find.text('Kashmore is marked on the map.'), findsOneWidget);
    expect(find.byType(DistrictLocatorMap), findsOneWidget);
    expect(find.text('What to do this month'), findsOneWidget);
  });

  test('map finds districts by exact name or known alias, never a guess', () {
    expect(findMapDistrict(testMap, 'Kashmore')?.name, 'Kashmore');
    expect(findMapDistrict(testMap, 'Vehari')?.name, 'Vihari');
    // Mirpur is in Azad Kashmir, not Mirpurkhas in Sindh.
    expect(findMapDistrict(testMap, 'Mirpur')?.name, 'Azad Kashmir');
    expect(findMapDistrict(testMap, 'Larkana'), isNull);
    expect(findMapDistrict(testMap, ''), isNull);
  });

  testWidgets('home card shows the live chance and opens the map screen', (
    tester,
  ) async {
    await setLanguage('en');
    await tester.pumpWidget(
      app(
        SingleChildScrollView(
          child: LiveDroughtCard(district: 'Kashmore', api: fakeApi()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('LIVE DROUGHT PREDICTIONS'), findsOneWidget);
    expect(find.text('90%'), findsOneWidget);
    expect(find.text('Severe'), findsOneWidget);
    await tester.tap(find.text('90%'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(DroughtPredictionScreen), findsOneWidget);
  });

  testWidgets('home card without a district asks for one', (tester) async {
    await setLanguage('en');
    await tester.pumpWidget(app(LiveDroughtCard(api: fakeApi())));
    await tester.pump();
    expect(
      find.text('Add your district in Profile to see its drought prediction.'),
      findsOneWidget,
    );
  });

  testWidgets('drought prediction in Urdu is right-to-left', (tester) async {
    await setLanguage('ur');
    await tester.pumpWidget(
      app(
        DroughtPredictionScreen(
          api: fakeApi(),
          initialDistrict: 'Kashmore',
          geographyLoader: loadTestMap,
        ),
        language: 'ur',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('شدید'), findsOneWidget);
    expect(find.text('خشک سالی کی تازہ پیشگوئیاں'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('شدید'))),
      TextDirection.rtl,
    );
  });

  testWidgets(
    'yield risk flags crops below the usual range and puts mine first',
    (tester) async {
      await setLanguage('en');
      final repo = YieldRepository(
        query: (locId) async {
          expect(locId, 'DIST_1');
          return [
            {
              'crop_name': 'Cotton',
              'method': 'AI_ENSEMBLE',
              'predicted_t_ha': 2.0,
              'usual_low_t_ha': 2.5,
              'change_vs_usual_pct': -20,
            },
            {
              'crop_name': 'Wheat',
              'method': 'AI_ENSEMBLE',
              'predicted_t_ha': 3.0,
              'usual_low_t_ha': 2.5,
              'change_vs_usual_pct': 5,
            },
          ];
        },
      );
      await tester.pumpWidget(
        app(
          YieldRiskScreen(
            repository: repo,
            catalog: () async => DistrictCatalog.fromList(const [
              District('Faisalabad', 'Punjab', 31.4, 73.1, id: 'DIST_1'),
            ]),
            initialDistrict: 'Faisalabad',
            crop: 'wheat',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Below usual'), findsOneWidget);
      expect(find.text('30.4 maunds per acre'), findsOneWidget);
      final wheat = tester.getTopLeft(find.text('Wheat')).dy;
      final cotton = tester.getTopLeft(find.text('Cotton')).dy;
      expect(wheat, lessThan(cotton));
    },
  );

  testWidgets('crop recommendations list the guidance', (tester) async {
    await setLanguage('en');
    await tester.pumpWidget(
      app(
        CropRecommendationsScreen(api: fakeApi(), initialDistrict: 'Kashmore'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Drought chance next month: 90%'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.check_circle_outline), findsNWidgets(4));
  });

  testWidgets('overview ranks districts and filters by province', (
    tester,
  ) async {
    await setLanguage('en');
    await tester.pumpWidget(app(PredictionsOverviewScreen(api: fakeApi())));
    await tester.pumpAndSettle();
    final kashmore = tester.getTopLeft(find.text('Kashmore')).dy;
    final faisalabad = tester.getTopLeft(find.text('Faisalabad')).dy;
    expect(kashmore, lessThan(faisalabad));
    expect(find.text('Severe: 1'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Punjab'));
    await tester.pumpAndSettle();
    expect(find.text('Kashmore'), findsNothing);
    expect(find.text('Faisalabad'), findsOneWidget);
  });

  testWidgets('only officer and admin roles see the overview', (tester) async {
    await setLanguage('en');
    await tester.pumpWidget(
      app(
        PredictionsHubScreen(
          profile: const UserProfile(
            uid: 'u',
            role: 'farmer',
            district: 'Kashmore',
          ),
          api: fakeApi(),
        ),
      ),
    );
    expect(find.text('Predictions overview'), findsNothing);
    expect(find.text('Yield risk'), findsOneWidget);
    await tester.pumpWidget(
      app(
        PredictionsHubScreen(
          profile: const UserProfile(uid: 'o', role: 'pdma_officer'),
          api: fakeApi(),
        ),
      ),
    );
    expect(find.text('Predictions overview'), findsOneWidget);
  });
}
