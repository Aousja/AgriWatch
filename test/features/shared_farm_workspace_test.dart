import 'package:agriwatch/features/fields/models/farm_field.dart';
import 'package:agriwatch/features/fields/repositories/farm_workspace_repository.dart';
import 'package:agriwatch/features/fields/repositories/shared_farm_workspace_repository.dart';
import 'package:agriwatch/features/irrigation/models/irrigation_event.dart';
import 'package:agriwatch/features/irrigation/models/irrigation_routine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'fields go to the shared table; watering stays on this phone per account',
    () async {
      final calls = <String, Map<String, dynamic>>{};
      var account = 'user-1';
      final repo = SharedFarmWorkspaceRepository(
        accountId: () => account,
        rpc: (fn, params) async {
          calls[fn] = params;
          if (fn == 'save_my_farm_fields_v1') return 8;
          return {
            'revision': 8,
            'fields': [
              {'id': 'f1', 'name': 'North', 'crop': 'wheat', 'area_acres': 2.5},
            ],
          };
        },
      );
      final workspace = FarmWorkspace(
        revision: 7,
        fields: const [
          FarmField(id: 'f1', name: 'North', crop: 'wheat', areaAcres: 2.5),
        ],
        routines: {
          'f1': IrrigationRoutine(
            fieldId: 'f1',
            lastIrrigationDate: DateTime(2026, 12, 1),
            intervalDays: 10,
            method: 'flood',
            preferredTime: '06:00',
          ),
        },
        events: [
          IrrigationEvent(
            id: 'e1',
            fieldId: 'f1',
            date: DateTime(2026, 12, 11),
            time: '06:00',
            method: 'flood',
            status: IrrigationEventStatus.planned,
          ),
          IrrigationEvent(
            id: 'e2',
            fieldId: 'gone',
            date: DateTime(2026, 12, 12),
            time: '06:00',
            method: 'flood',
            status: IrrigationEventStatus.planned,
          ),
        ],
      );

      expect(await repo.save(workspace), 8);
      final sent = calls['save_my_farm_fields_v1']!;
      expect(sent['expected_revision'], 7);
      expect(sent['fields'], [
        {'id': 'f1', 'name': 'North', 'crop': 'wheat', 'area_acres': 2.5},
      ]);
      expect(sent.containsKey('routines'), isFalse);

      final loaded = await repo.load();
      expect(loaded.revision, 8);
      expect(loaded.fields.single.name, 'North');
      expect(loaded.routines.keys, ['f1']);
      // An event for a field deleted elsewhere is dropped.
      expect(loaded.events.map((e) => e.id), ['e1']);

      account = 'user-2';
      final other = await repo.load();
      expect(other.routines, isEmpty);
      expect(other.events, isEmpty);
    },
  );

  test('no account means no farm storage', () async {
    final repo = SharedFarmWorkspaceRepository(
      accountId: () => null,
      rpc: (fn, params) async => fail('must not call $fn'),
    );
    expect(repo.load, throwsStateError);
  });
}
