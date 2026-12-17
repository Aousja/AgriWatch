import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

/// AgriWatch drought pipeline (M03/M05). Its public `/locations` list gives
/// every district's canonical name and centre point.
const agriwatchPipelineUrl = String.fromEnvironment(
  'AGRIWATCH_PIPELINE_URL',
  defaultValue: 'https://agriwatch-pipeline.vercel.app',
);

/// Pakistan bounds the irrigation backend accepts for a farm.
const minLatitude = 23.5, maxLatitude = 37.2;
const minLongitude = 60.8, maxLongitude = 77.9;

bool insidePakistan(double lat, double lon) =>
    lat >= minLatitude &&
    lat <= maxLatitude &&
    lon >= minLongitude &&
    lon <= maxLongitude;

class District {
  const District(
    this.name,
    this.province,
    this.latitude,
    this.longitude, {
    this.id = '',
  });

  /// Pipeline id, e.g. `DIST_PK501`; also names the district's push topic.
  final String id;
  final String name;
  final String province;
  final double latitude;
  final double longitude;
}

class DistrictCatalog {
  DistrictCatalog._(this.districts);

  /// A catalog from a fixed list, for tests.
  factory DistrictCatalog.fromList(List<District> districts) =>
      DistrictCatalog._(districts);
  final List<District> districts;

  static DistrictCatalog? _cache;

  /// Loads once per app session; later calls reuse the list.
  static Future<DistrictCatalog> load({http.Client? client}) async {
    final cached = _cache;
    if (cached != null) return cached;
    final c = client ?? http.Client();
    try {
      final response = await c
          .get(Uri.parse('$agriwatchPipelineUrl/locations'))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw StateError('locations HTTP ${response.statusCode}');
      }
      final rows = jsonDecode(utf8.decode(response.bodyBytes)) as List;
      final districts = <District>[
        for (final row in rows.cast<Map<String, dynamic>>())
          if (row['level'] == 'district' &&
              row['lat'] is num &&
              row['lon'] is num)
            District(
              row['name'] as String,
              row['province'] as String? ?? '',
              (row['lat'] as num).toDouble(),
              (row['lon'] as num).toDouble(),
              id: row['loc_id'] as String? ?? '',
            ),
      ]..sort((a, b) => a.name.compareTo(b.name));
      return _cache = DistrictCatalog._(districts);
    } finally {
      if (client == null) c.close();
    }
  }

  static String _key(String name) =>
      name.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');

  /// App (geoBoundaries 2019) names that the pipeline spells differently,
  /// or that it splits into several districts.
  static const _aliases = <String, List<String>>{
    'battagram': ['Batagram'],
    'chitral': ['Chitral Upper', 'Chitral Lower'],
    'deraismailkhan': ['D. I. Khan'],
    'diamer': ['Diamir'],
    'islamabadcapitalterritory': ['Islamabad'],
    'jafarabad': ['Jaffarabad'],
    'karachi': [
      'Central Karachi',
      'East Karachi',
      'Korangi Karachi',
      'Malir Karachi',
      'South Karachi',
      'West Karachi',
    ],
    'kohistan': ['Kohistan Upper', 'Kohistan Lower', 'Kolai Palas Kohistan'],
    'layyah': ['Leiah'],
    'naushehroferoze': ['Naushahro Feroze'],
    'nawabshah': ['Shaheed Benazir Abad'],
    'qambarshahdadkot': ['Kambar Shahdad Kot'],
    'qillaabdullah': ['Killa Abdullah'],
    'qillasaifullah': ['Killa Saifullah'],
    'sheikhpura': ['Sheikhupura'],
    'vihari': ['Vehari'],
  };

  /// Every pipeline district a name refers to: one for most names, several
  /// for districts the pipeline splits (Karachi, Chitral, Kohistan).
  List<District> allByName(String? name) {
    if (name == null || name.trim().isEmpty) return const [];
    final key = _key(name);
    final wanted = {
      key,
      for (final alias in _aliases[key] ?? const <String>[]) _key(alias),
    };
    return [
      for (final d in districts)
        if (wanted.contains(_key(d.name))) d,
    ];
  }

  /// Matches "D.I. Khan", "D. I. Khan" and "Dera Ismail Khan" to the same
  /// district. For a split district, returns its first part.
  District? byName(String? name) {
    final matches = allByName(name);
    return matches.isEmpty ? null : matches.first;
  }

  District? nearest(double lat, double lon) {
    District? best;
    var bestDistance = double.infinity;
    final cosLat = math.cos(lat * math.pi / 180);
    for (final d in districts) {
      final dLat = d.latitude - lat;
      final dLon = (d.longitude - lon) * cosLat;
      final distance = dLat * dLat + dLon * dLon;
      if (distance < bestDistance) {
        bestDistance = distance;
        best = d;
      }
    }
    return best;
  }
}
