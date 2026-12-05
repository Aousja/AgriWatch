import 'package:agriwatch/core/design/app_design.dart';
import 'package:agriwatch/core/services/local_storage_service.dart';
import 'package:agriwatch/features/authority/authority_repository.dart';
import 'package:agriwatch/features/authority/authority_workspace.dart';
import 'package:agriwatch/features/profile/models/user_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const member = AuthorityMembership(
  id: 'member',
  organization: 'Verified test organization',
  jurisdiction: 'Lahore, Punjab',
  designation: 'Reviewer',
  capabilities: {'case.read', 'case.review', 'case.respond'},
);

class FixtureRepository implements AuthorityRepository {
  List<AuthorityMembership> approved = [member];
  bool fail = false;
  @override
  Future<List<AuthorityMembership>> memberships() async {
    if (fail) throw StateError('offline');
    return approved;
  }

  @override
  Future<List<Map<String, dynamic>>> cases(String membership) async => [];
  @override
  Future<List<Map<String, dynamic>>> notifications(String membership) async =>
      [];
  @override
  Future<List<Map<String, dynamic>>> destinations(
    String membership,
    String caseId,
    String action,
  ) async => [];
  @override
  Future<void> act({
    required String membership,
    required String caseId,
    required int revision,
    required String action,
    required String message,
    required String requestId,
    String? destination,
  }) async {}
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    await LocalStorageService.init();
  });
  Future<void> mount(WidgetTester tester, FixtureRepository repository) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppDesign.theme(),
          home: AuthorityWorkspace(
            profile: const UserProfile(
              uid: 'test',
              name: 'Sana Ali',
              role: 'authority',
            ),
            repository: repository,
          ),
        ),
      );
  testWidgets(
    'verified authority gets name and scoped workspace, no farmer tools',
    (tester) async {
      await mount(tester, FixtureRepository());
      await tester.pumpAndSettle();
      expect(find.text('Welcome, Sana'), findsOneWidget);
      expect(find.text('Verified test organization'), findsOneWidget);
      expect(find.text('My Fields'), findsNothing);
      expect(find.text('Irrigation Plans'), findsNothing);
      expect(find.text('Alert management'), findsNothing);
      await tester.tap(find.text('Cases'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No cases are currently assigned or available within your authorized scope.',
        ),
        findsOneWidget,
      );
    },
  );
  testWidgets('pending/rejected applicant never receives case overview', (
    tester,
  ) async {
    await mount(tester, FixtureRepository()..approved = []);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Institutional access is not active'),
      findsOneWidget,
    );
    expect(find.text('Assigned complaints'), findsNothing);
  });
  testWidgets('failure is unavailable, not fabricated zero cases', (
    tester,
  ) async {
    await mount(tester, FixtureRepository()..fail = true);
    await tester.pumpAndSettle();
    expect(find.textContaining('workspace is unavailable'), findsOneWidget);
    expect(find.text('Assigned complaints'), findsNothing);
  });
  testWidgets('refresh removes data after membership revocation', (
    tester,
  ) async {
    final repository = FixtureRepository();
    await mount(tester, repository);
    await tester.pumpAndSettle();
    repository.approved = [];
    await tester.tap(find.byTooltip('Refresh access'));
    await tester.pumpAndSettle();
    expect(find.text('Verified test organization'), findsNothing);
    expect(
      find.textContaining('Institutional access is not active'),
      findsOneWidget,
    );
  });
  test('actions require both assignment and individual capabilities', () {
    expect(authorityActions(member, {'status': 'Assigned', 'assigned': true}), {
      'review': 'Start review',
    });
    expect(
      authorityActions(member, {
        'status': 'Under review',
        'assigned': true,
      }).keys,
      contains('respond'),
    );
    expect(
      authorityActions(member, {
        'status': 'Under review',
        'assigned': true,
      }).keys,
      isNot(contains('resolve')),
    );
    expect(
      authorityActions(member, {'status': 'Under review', 'assigned': false}),
      isEmpty,
    );
    expect(
      authorityActions(member, {'status': 'Closed', 'assigned': true}),
      isEmpty,
    );
  });
}
