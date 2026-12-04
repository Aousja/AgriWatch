import 'package:agriwatch/features/fields/repositories/farm_workspace_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unknown acreage stays null through the persistence contract', () {
    final workspace = FarmWorkspace.fromMap({
      'revision': 0,
      'fields': [
        {'id': 'f', 'name': 'Field', 'crop': 'Wheat', 'area_acres': null},
      ],
      'routines': [],
      'events': [],
    });
    expect(workspace.fields.single.areaAcres, isNull);
    expect(
      (workspace.toParameters()['fields'] as List).single['area_acres'],
      isNull,
    );
  });
  test(
    'farm records preserve stable IDs, calendar dates and revision without sending owner IDs',
    () {
      final workspace = FarmWorkspace.fromMap({
        'revision': 8,
        'fields': [
          {
            'id': 'field-1',
            'name': 'North',
            'crop': 'Wheat',
            'area_acres': 2.5,
          },
        ],
        'routines': [
          {
            'field_id': 'field-1',
            'last_date': '2026-12-01',
            'interval_days': 7,
            'method': 'Drip irrigation',
            'preferred_time': '08:30',
          },
        ],
        'events': [
          {
            'id': 'event-1',
            'field_id': 'field-1',
            'event_date': '2026-12-08',
            'event_time': '08:30',
            'method': 'Drip irrigation',
            'status': 'planned',
          },
        ],
      });
      final params = workspace.toParameters();
      expect(params['expected_revision'], 8);
      expect((params['fields'] as List).single['area_acres'], 2.5);
      expect((params['events'] as List).single['event_date'], '2026-12-08');
      expect((params['routines'] as List).single['field_id'], 'field-1');
      expect(params.toString(), isNot(contains('owner_uid')));
    },
  );
  test(
    'unknown stored event status is rejected instead of treated as completed',
    () {
      expect(
        () => FarmWorkspace.fromMap({
          'revision': 0,
          'fields': [],
          'routines': [],
          'events': [
            {
              'id': 'x',
              'field_id': 'f',
              'event_date': '2026-12-01',
              'event_time': '08:00',
              'method': 'Drip',
              'status': 'unknown',
            },
          ],
        }),
        throwsArgumentError,
      );
    },
  );
}
