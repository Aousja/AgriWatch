import 'package:agriwatch/core/design/unsaved_changes_guard.dart';
import 'package:agriwatch/features/explore/models/district_labels.dart';

import 'package:agriwatch/core/services/local_storage_service.dart';
import 'package:agriwatch/features/explore/models/environmental_record.dart';
import 'package:agriwatch/features/explore/services/environmental_repository.dart';
import 'package:agriwatch/features/irrigation/models/irrigation_routine.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:agriwatch/features/explore/models/explore_geography.dart';
import 'package:agriwatch/features/auth/screens/password_recovery_screen.dart';
import 'package:agriwatch/features/auth/screens/phone_screen.dart';
import 'package:agriwatch/features/auth/widgets/confirm_sign_out.dart';
import 'package:agriwatch/features/home/home_screen.dart';
import 'package:agriwatch/features/profile/models/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    await LocalStorageService.init();
  });

  testWidgets(
    'sign-out cancellation keeps the session and confirmation invokes the service once',
    (tester) async {
      var calls = 0;
      bool? signedOut;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  signedOut = await confirmSignOut(
                    context,
                    signOut: () async {
                      calls++;
                    },
                  );
                },
                child: const Text('Leave'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(calls, 0);
      expect(signedOut, false);
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(signedOut, true);
    },
  );

  testWidgets('confirmed logout replaces the workspace with sign-in', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => signOutToAuthentication(
                context,
                signOut: () async {
                  // Simulate an auth listener replacing the workspace first.
                  navigator.currentState!.pushReplacement<void, void>(
                    PageRouteBuilder<void>(
                      pageBuilder: (_, _, _) =>
                          const Scaffold(body: Text('Signed out')),
                      transitionDuration: Duration.zero,
                    ),
                  );
                  await Future<void>.delayed(const Duration(milliseconds: 50));
                },
              ),
              child: const Text('Leave workspace'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Leave workspace'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(tester.widget<PhoneScreen>(find.byType(PhoneScreen)).mode, 'signIn');
    expect(navigator.currentState!.canPop(), isFalse);
    expect(find.text('Leave workspace'), findsNothing);
  });

  testWidgets(
    'recovery waits for the real operation and preserves email on failure',
    (tester) async {
      final pending = Completer<void>();
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PasswordRecoveryScreen(
            sendReset: (email) {
              calls++;
              expect(email, 'test@example.invalid');
              return pending.future;
            },
          ),
        ),
      );
      await tester.enterText(
        find.byType(TextFormField),
        'test@example.invalid',
      );
      await tester.tap(find.text('Send reset instructions'));
      await tester.pump();
      expect(calls, 1);
      expect(find.textContaining('If this address has'), findsNothing);
      pending.completeError(StateError('offline'));
      await tester.pumpAndSettle();
      expect(find.text('test@example.invalid'), findsOneWidget);
      expect(find.textContaining('could not be confirmed'), findsOneWidget);
    },
  );

  testWidgets('Home opens a nested Explore route with Back', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            profile: UserProfile(
              uid: 'test-only',
              role: 'citizen',
              district: 'Lahore',
            ),
          ),
        ),
      ),
    );
    await tester.scrollUntilVisible(find.text('Explore Pakistan'), 150);
    await tester.tap(find.text('Explore Pakistan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(BackButton), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  test(
    'all bundled boundaries have Urdu search labels without changing IDs',
    () async {
      final geography = ExploreGeography.fromMap(
        jsonDecode(
              File('assets/data/pakistan-geography.json').readAsStringSync(),
            )
            as Map<String, dynamic>,
      );
      for (final district in geography.districts) {
        expect(
          districtUrduLabels.containsKey(district.name),
          isTrue,
          reason: district.name,
        );
        expect(
          districtMatches(district.name, districtUrduLabels[district.name]!),
          isTrue,
        );
        expect(district.id, isNotEmpty);
      }
      expect(districtMatches('Lahore', 'لاہور'), isTrue);
      expect(districtMatches('Karachi', 'كراچی'), isTrue);
      expect(districtMatches('Lahore', 'Karachi'), isFalse);
    },
  );

  testWidgets('Back preserves an unsaved draft until discard is confirmed', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => UnsavedChangesGuard(
                    hasChanges: () => controller.text.isNotEmpty,
                    child: Scaffold(
                      appBar: AppBar(title: const Text('Edit')),
                      body: TextField(controller: controller),
                    ),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Keep this draft');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard unsaved changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Keep this draft'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  test('invalid watering interval fails promptly instead of looping', () {
    final routine = IrrigationRoutine(
      fieldId: 'test',
      lastIrrigationDate: DateTime(2020),
      intervalDays: 0,
      method: 'manual',
      preferredTime: '08:00',
    );
    expect(() => routine.nextPlannedDate(), throwsStateError);
  });

  const location = GeographicIdentity(
    id: 'test-only',
    level: GeographicLevel.district,
    catalogVersion: 'test-only',
  );
  test('missing environmental data cannot be represented as zero', () {
    expect(
      () => EnvironmentalRecord(
        location: location,
        indicator: EnvironmentalIndicator.rainfall,
        kind: EnvironmentalKind.observation,
        availability: DataAvailability.unavailable,
        value: 0,
      ),
      throwsArgumentError,
    );
    final zero = EnvironmentalRecord(
      location: location,
      indicator: EnvironmentalIndicator.rainfall,
      kind: EnvironmentalKind.observation,
      availability: DataAvailability.available,
      value: 0,
      unit: 'mm',
      source: 'test fixture',
      observedAt: DateTime.utc(2026),
    );
    expect(zero.value, 0);
  });
  test('cache timestamp cannot replace provenance or forecast validity', () {
    expect(
      () => EnvironmentalRecord(
        location: location,
        indicator: EnvironmentalIndicator.ndvi,
        kind: EnvironmentalKind.observation,
        availability: DataAvailability.stale,
        value: .2,
        unit: '1',
        source: 'fixture',
        cachedAt: DateTime.utc(2026),
      ),
      throwsArgumentError,
    );
    expect(
      () => EnvironmentalRecord(
        location: location,
        indicator: EnvironmentalIndicator.droughtRisk,
        kind: EnvironmentalKind.prediction,
        availability: DataAvailability.available,
        value: .2,
        unit: 'score',
        source: 'fixture',
      ),
      throwsArgumentError,
    );
  });
  test(
    'unconnected repository reports unavailable, not an empty history',
    () async {
      expect(
        const UnavailableEnvironmentalRepository().latest(location),
        throwsA(isA<EnvironmentalServiceUnavailable>()),
      );
    },
  );
}
