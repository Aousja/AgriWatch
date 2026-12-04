// SDK handle is a test double only, never application inheritance.
// ignore_for_file: subtype_of_sealed_class
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agriwatch/core/design/app_design.dart';
import 'package:agriwatch/core/services/local_storage_service.dart';
import 'package:agriwatch/features/profile/screens/profile_setup_screen.dart';

class SetupUser extends Fake implements User {
  @override
  String get uid => 'test-only';
  @override
  String? get phoneNumber => null;
  @override
  String? get email => 'test@example.invalid';
  @override
  String? get photoURL => null;
}

void main() {
  testWidgets(
    'citizen reviews before save, unlinked phone is honest, failure retains details',
    (tester) async {
      SharedPreferences.setMockInitialValues({'language': 'en'});
      await LocalStorageService.init();
      var saves = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppDesign.theme(),
          home: ProfileSetupScreen(
            user: SetupUser(),
            saveProfile: (profile) async {
              saves++;
              expect(profile.role, 'citizen');
              expect(profile.name, 'Test Person');
              expect(profile.phoneNumber, isNull);
              throw StateError('offline');
            },
          ),
        ),
      );
      await tester.scrollUntilVisible(
        find.text('General Public'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('General Public'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Continue as General Public'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Continue as General Public'));
      await tester.pumpAndSettle();
      expect(find.text('Not linked'), findsOneWidget);
      expect(find.text('Verified'), findsNothing);
      await tester.enterText(find.byType(TextFormField).first, 'Test Person');
      await tester.scrollUntilVisible(
        find.text('Continue'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Review your details'), findsOneWidget);
      expect(saves, 0);
      expect(
        find.textContaining('After saving, open Farm fields'),
        findsNothing,
      );
      await tester.scrollUntilVisible(
        find.text('Confirm and save profile'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Confirm and save profile'));
      await tester.pumpAndSettle();
      expect(saves, 1);
      expect(find.text('Test Person'), findsOneWidget);
      expect(find.textContaining('Your entries are kept'), findsOneWidget);
    },
  );
}
