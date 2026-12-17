import 'package:agriwatch/irrigation/api/farm_defaults.dart';
import 'package:agriwatch/irrigation/api/locations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rabi season defaults to wheat sown mid-November', () {
    expect(seasonalCrop(DateTime(2026, 12, 16)), (
      'wheat',
      DateTime(2026, 11, 15),
    ));
    expect(seasonalCrop(DateTime(2027, 3, 2)), (
      'wheat',
      DateTime(2026, 11, 15),
    ));
  });

  test('kharif season defaults to cotton sown in May', () {
    expect(seasonalCrop(DateTime(2026, 7, 10)), (
      'cotton',
      DateTime(2026, 5, 1),
    ));
  });

  test('sowing date is never in the future', () {
    final (_, sowing) = seasonalCrop(DateTime(2026, 11, 3));
    expect(sowing, DateTime(2026, 11, 3));
  });

  test('farm points must be inside Pakistan', () {
    expect(insidePakistan(31.42, 73.08), isTrue); // Faisalabad
    expect(insidePakistan(51.5, -0.12), isFalse); // London
  });
}
