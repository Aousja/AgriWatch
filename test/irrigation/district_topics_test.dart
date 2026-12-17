import 'package:agriwatch/core/services/push_notification_service.dart';
import 'package:agriwatch/irrigation/api/locations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final catalog = DistrictCatalog.fromList(const [
    District('Vehari', 'Punjab', 30.0, 72.3, id: 'DIST_PK335'),
    District('D. I. Khan', 'Khyber Pakhtunkhwa', 31.8, 70.9, id: 'DIST_PK509'),
    District('East Karachi', 'Sindh', 24.9, 67.1, id: 'DIST_PK701'),
    District('West Karachi', 'Sindh', 24.9, 66.9, id: 'DIST_PK702'),
    District('Faisalabad', 'Punjab', 31.4, 73.1, id: 'DIST_PK301'),
  ]);

  test('app spellings match pipeline districts', () {
    expect(catalog.byName('Vihari')?.id, 'DIST_PK335');
    expect(catalog.byName('Dera Ismail Khan')?.id, 'DIST_PK509');
    expect(catalog.byName('d.i. khan')?.id, 'DIST_PK509');
    expect(catalog.byName('Faisalabad')?.id, 'DIST_PK301');
    expect(catalog.byName('Nowhere'), isNull);
  });

  test('a split district matches all of its parts', () {
    expect(catalog.allByName('Karachi').map((d) => d.id), [
      'DIST_PK701',
      'DIST_PK702',
    ]);
  });

  test('topics use the pipeline id the server sends to', () {
    expect(
      PushNotificationService.topicsFor(
        district: 'Vihari',
        role: 'farmer',
        districtIds: const ['DIST_PK335'],
      ),
      ['agriwatch_alerts', 'district_dist_pk335', 'role_farmer'],
    );
  });

  test('an unmatched district falls back to its name', () {
    expect(PushNotificationService.topicsFor(district: 'Some Place'), [
      'agriwatch_alerts',
      'district_some_place',
    ]);
  });
}
