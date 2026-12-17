import 'device_location.dart';
import 'irrigation_api.dart';
import 'locations.dart';

/// Crop in the field for this season, with a typical Punjab sowing date:
/// wheat (rabi) sown mid-November, cotton (kharif) sown early May.
(String crop, DateTime sowing) seasonalCrop(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final DateTime sowing;
  final String crop;
  if (now.month >= 11 || now.month <= 4) {
    crop = 'wheat';
    sowing = DateTime(now.month >= 11 ? now.year : now.year - 1, 11, 15);
  } else {
    crop = 'cotton';
    sowing = DateTime(now.year, 5, 1);
  }
  return (crop, sowing.isAfter(today) ? today : sowing);
}

/// Builds a farm the farmer did not have to type: location from the phone
/// (or the centre of their profile district), crop and sowing date from the
/// season, and safe defaults for the rest. Returns null when no location can
/// be found, so the caller can ask for one on the map instead.
Future<Map<String, dynamic>?> automaticFarmProfile({
  required String language,
  String? profileDistrict,
  DateTime? now,
}) async {
  DistrictCatalog? catalog;
  try {
    catalog = await DistrictCatalog.load();
  } catch (_) {
    catalog = null;
  }

  double? lat, lon;
  String? district;
  final position = await currentPosition();
  if (position != null &&
      insidePakistan(position.latitude, position.longitude)) {
    lat = position.latitude;
    lon = position.longitude;
    district = catalog?.nearest(lat, lon)?.name ?? profileDistrict;
  } else {
    final home = catalog?.byName(profileDistrict);
    if (home != null) {
      lat = home.latitude;
      lon = home.longitude;
      district = home.name;
    }
  }
  if (lat == null || lon == null || district == null || district.length < 2) {
    return null;
  }

  final (crop, sowing) = seasonalCrop(now ?? DateTime.now());
  return {
    'district': district,
    'latitude': lat,
    'longitude': lon,
    'crop': crop,
    'sowing_date': isoDate(sowing),
    'soil_texture': 'loam',
    // A canal needs a warabandi day we cannot guess; the farmer can switch.
    'water_source': 'tubewell',
    'canal_turn_weekday': null,
    'area_acres': 1.0,
    'tubewell_discharge_lps': null,
    'language': language,
  };
}
