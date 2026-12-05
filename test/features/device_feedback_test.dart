import 'package:agriwatch/core/design/app_design.dart';
import 'package:agriwatch/core/services/local_storage_service.dart';
import 'package:agriwatch/features/home/home_screen.dart';
import 'package:agriwatch/features/language/language_screen.dart';
import 'package:agriwatch/features/profile/models/user_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    await LocalStorageService.init();
  });

  testWidgets('both roles greet by registered name, update on account change', (
    tester,
  ) async {
    for (final role in ['citizen', 'farmer']) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppDesign.theme(),
          home: Scaffold(
            body: HomeScreen(
              profile: UserProfile(uid: role, name: 'Ahmed Khan', role: role),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ahmed'), findsOneWidget);
      expect(find.text('General Public'), findsNothing);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: AppDesign.theme(),
        home: const Scaffold(
          body: HomeScreen(
            profile: UserProfile(
              uid: 'another-user',
              name: 'Sana Ali',
              role: 'citizen',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sana'), findsOneWidget);
    expect(find.text('Ahmed'), findsNothing);
  });

  testWidgets(
    'missing name offers profile completion without a role greeting',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppDesign.theme(),
          home: const Scaffold(
            body: HomeScreen(
              profile: UserProfile(
                uid: 'missing-name',
                name: ' ',
                role: 'farmer',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Welcome'), findsOneWidget);
      expect(find.text('Complete your profile'), findsOneWidget);
      expect(find.text('Farmer'), findsNothing);
    },
  );

  for (final width in [320.0, 393.0]) {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('language screen fits width $width at text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppDesign.theme(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const LanguageScreen(),
          ),
        );
        await tester.pumpAndSettle();
        final logo = tester.widget<Image>(find.byType(Image).first);
        expect(logo.width, 230);
        expect(logo.height, 230);
        await tester.ensureVisible(find.text('اردو'));
        await tester.tap(find.text('اردو'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
          isNotNull,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
