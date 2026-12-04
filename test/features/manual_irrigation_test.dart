import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agriwatch/core/services/local_storage_service.dart';
import 'package:agriwatch/features/fields/models/farm_field.dart';
import 'package:agriwatch/features/irrigation/models/irrigation_event.dart';
import 'package:agriwatch/features/irrigation/models/irrigation_routine.dart';
import 'package:agriwatch/features/irrigation/screens/irrigation_screen.dart';
import 'package:agriwatch/features/irrigation/screens/watering_event_form_screen.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    await LocalStorageService.init();
  });
  const field = FarmField(id: 'f', name: 'North', crop: 'Wheat', areaAcres: 2);
  final routine = IrrigationRoutine(
    fieldId: 'f',
    lastIrrigationDate: DateTime(2026, 1, 1),
    intervalDays: 7,
    method: 'Drip irrigation',
    preferredTime: '06:00',
  );
  testWidgets(
    'completed history can be edited without becoming a future plan',
    (tester) async {
      final original = IrrigationEvent(
        id: 'history',
        fieldId: 'f',
        date: DateTime(2025, 1, 1),
        time: '06:00',
        method: 'Legacy method',
        status: IrrigationEventStatus.completed,
      );
      IrrigationEvent? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  saved = await Navigator.of(context).push<IrrigationEvent>(
                    MaterialPageRoute(
                      builder: (_) => WateringEventFormScreen(
                        field: field,
                        existingEvents: [original],
                        routine: routine,
                        event: original,
                      ),
                    ),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save watering'));
      await tester.tap(find.text('Save watering'));
      await tester.pumpAndSettle();
      expect(saved?.id, original.id);
      expect(saved?.date, original.date);
      expect(saved?.status, IrrigationEventStatus.completed);
      expect(saved?.method, 'Legacy method');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'removing a schedule preserves history and keeps manual tools available',
    (tester) async {
      Map<String, IrrigationRoutine>? saved;
      var eventWrites = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: IrrigationScreen(
            fields: const [field],
            selectedFieldId: 'f',
            routines: {'f': routine},
            events: [
              IrrigationEvent(
                id: 'h',
                fieldId: 'f',
                date: DateTime(2025, 1, 1),
                time: '06:00',
                method: 'Drip irrigation',
                status: IrrigationEventStatus.completed,
              ),
            ],
            onFieldSelected: (_) {},
            onRoutinesChanged: (value) => saved = value,
            onEventsChanged: (_) => eventWrites++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Remove schedule'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('Remove schedule')),
        alignment: .5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove schedule'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(saved, isEmpty);
      expect(eventWrites, 0);
      await tester.scrollUntilVisible(
        find.text('Record completed watering'),
        350,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Record completed watering'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
