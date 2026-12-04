import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agriwatch/core/services/local_storage_service.dart';
import 'package:agriwatch/features/home/home_screen.dart';
import 'package:agriwatch/features/profile/models/user_profile.dart';
import 'package:agriwatch/features/fields/models/farm_field.dart';
import 'package:agriwatch/features/fields/screens/fields_screen.dart';
import 'package:agriwatch/features/fields/repositories/farm_workspace_repository.dart';

class Store extends FarmWorkspaceRepository {
  final saves = <FarmWorkspace>[];
  final pending = <Completer<int>>[];
  int loads = 0;
  @override
  Future<FarmWorkspace> load() async {
    loads++;
    return const FarmWorkspace(
      revision: 3,
      fields: [],
      routines: {},
      events: [],
    );
  }

  @override
  Future<int> save(FarmWorkspace workspace) {
    saves.add(workspace);
    final result = Completer<int>();
    pending.add(result);
    return result.future;
  }
}

class PendingStore extends Store {
  final reads = <Completer<FarmWorkspace>>[];
  @override
  Future<FarmWorkspace> load() {
    final result = Completer<FarmWorkspace>();
    reads.add(result);
    return result.future;
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    await LocalStorageService.init();
  });
  testWidgets(
    'role changes invalidate pending farm reads even for the same UID',
    (tester) async {
      final store = PendingStore();
      Widget app(String role) => MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            profile: UserProfile(uid: 'test-only', role: role, name: 'Test'),
            farmRepository: store,
          ),
        ),
      );
      await tester.pumpWidget(app('farmer'));
      await tester.pump();
      await tester.pumpWidget(app('citizen'));
      await tester.pump();
      await tester.pumpWidget(app('farmer'));
      await tester.pump();
      expect(store.reads.length, 2);
      store.reads.first.complete(
        const FarmWorkspace(
          revision: 1,
          fields: [
            FarmField(
              id: 'old',
              name: 'Old account state',
              crop: 'Wheat',
              areaAcres: 1,
            ),
          ],
          routines: {},
          events: [],
        ),
      );
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Farm fields'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Farm fields'));
      await tester.pump();
      expect(find.byType(FieldsScreen), findsNothing);
      store.reads.last.complete(
        const FarmWorkspace(revision: 0, fields: [], routines: {}, events: []),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FieldsScreen), findsNothing);
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Farm fields'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Farm fields'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<FieldsScreen>(find.byType(FieldsScreen)).initialFields,
        isEmpty,
      );
    },
  );
  testWidgets(
    'accepted field edits queue snapshots and retain failed save for retry',
    (tester) async {
      final store = Store();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeScreen(
              profile: const UserProfile(
                uid: 'test-only',
                role: 'farmer',
                name: 'Test',
              ),
              farmRepository: store,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(store.loads, 1);
      await tester.scrollUntilVisible(
        find.text('Farm fields'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Farm fields'));
      await tester.pumpAndSettle();
      final screen = tester.widget<FieldsScreen>(find.byType(FieldsScreen));
      screen.onFieldAdded(
        const FarmField(id: 'a', name: 'A', crop: 'Wheat', areaAcres: 1),
      );
      screen.onFieldAdded(
        const FarmField(id: 'b', name: 'B', crop: 'Wheat', areaAcres: 2),
      );
      expect(store.saves.length, 1);
      expect(store.saves.first.fields.length, 1);
      store.pending.first.complete(4);
      await tester.pump();
      expect(store.saves.length, 2);
      expect(store.saves.last.revision, 4);
      expect(store.saves.last.fields.length, 2);
      store.pending.last.completeError(StateError('offline'));
      await tester.pump();
      expect(
        find.textContaining('Save could not be confirmed'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Save to account'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save to account'));
      await tester.pump();
      expect(identical(store.saves[1], store.saves.last), isTrue);
      expect(store.saves.last.fields.length, 2);
      store.pending.last.complete(5);
      await tester.pumpAndSettle();
    },
  );
}
