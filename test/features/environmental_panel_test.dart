import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agriwatch/core/services/local_storage_service.dart';
import 'package:agriwatch/features/explore/models/environmental_record.dart';
import 'package:agriwatch/features/explore/models/geographic_crosswalk.dart';
import 'package:agriwatch/features/explore/services/environmental_repository.dart';
import 'package:agriwatch/features/explore/widgets/environmental_panel.dart';

class Records extends Fake implements EnvironmentalRepository {
  final requests = <String, Completer<List<EnvironmentalRecord>>>{};
  @override
  Future<List<EnvironmentalRecord>> latest(GeographicIdentity location) =>
      (requests[location.id] = Completer()).future;
}

const a = GeographicIdentity(
  id: 'a',
  level: GeographicLevel.district,
  catalogVersion: 'test',
);
const b = GeographicIdentity(
  id: 'b',
  level: GeographicLevel.district,
  catalogVersion: 'test',
);
EnvironmentalRecord record(GeographicIdentity location, double value) =>
    EnvironmentalRecord(
      location: location,
      indicator: EnvironmentalIndicator.rainfall,
      kind: EnvironmentalKind.observation,
      availability: DataAvailability.available,
      value: value,
      unit: 'mm',
      source: 'test-only',
      observedAt: DateTime.utc(2026, 1, 1),
    );
void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    await LocalStorageService.init();
  });
  testWidgets('district switch ignores old response and displays provenance', (
    tester,
  ) async {
    final repository = Records();
    Widget panel(GeographicIdentity location) => MaterialApp(
      home: Scaffold(
        body: EnvironmentalPanel(
          repository: repository,
          location: location,
          mode: 'overview',
          unavailable: const Text('Unavailable'),
        ),
      ),
    );
    await tester.pumpWidget(panel(a));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpWidget(panel(b));
    repository.requests['a']!.complete([record(a, 99)]);
    await tester.pump();
    expect(find.textContaining('99.0'), findsNothing);
    repository.requests['b']!.complete([record(b, 2)]);
    await tester.pump();
    expect(find.text('2.0 mm'), findsOneWidget);
    expect(find.textContaining('test-only'), findsOneWidget);
  });
  test('crosswalk refuses guessed, unreviewed and split mappings', () {
    final entry = GeographicCrosswalkEntry(
      boundaryId: 'a',
      boundaryCatalog: 'local',
      target: b,
      coverage: CoverageKind.mappedOnly,
      reviewed: true,
    );
    expect(
      GeographicCrosswalk([entry]).resolve('local', 'a')?.coverage,
      CoverageKind.mappedOnly,
    );
    expect(GeographicCrosswalk([entry, entry]).resolve('local', 'a'), isNull);
    expect(GeographicCrosswalk([entry]).resolve('other', 'a'), isNull);
  });
  test('mapped-only registry entries cannot become observations', () {
    expect(
      () => EnvironmentalRecord(
        location: a,
        indicator: EnvironmentalIndicator.rainfall,
        kind: EnvironmentalKind.observation,
        availability: DataAvailability.available,
        value: 1,
        unit: 'mm',
        source: 'fixture',
        observedAt: DateTime.utc(2026),
        coverage: CoverageKind.mappedOnly,
      ),
      throwsArgumentError,
    );
  });
}
