import 'package:flutter/material.dart';

class ExploreBoundary {
  ExploreBoundary({
    required this.id,
    required this.name,
    required this.province,
    required this.pathData,
    required this.center,
    required this.bounds,
  });

  final String id;
  final String name;
  final String? province;
  final String pathData;
  final Offset center;
  final Rect bounds;

  late final Path path = _parsePath(pathData);

  factory ExploreBoundary.fromMap(Map<String, dynamic> map) {
    final center = (map['center'] as List).cast<num>();
    final bounds = (map['bounds'] as List).cast<num>();
    return ExploreBoundary(
      id: map['id'] as String,
      name: map['name'] as String,
      province: map['province'] as String?,
      pathData: map['path'] as String,
      center: Offset(center[0].toDouble(), center[1].toDouble()),
      bounds: Rect.fromLTRB(
        bounds[0].toDouble(),
        bounds[1].toDouble(),
        bounds[2].toDouble(),
        bounds[3].toDouble(),
      ),
    );
  }

  static Path _parsePath(String source) {
    final tokens = RegExp(r'[MLZ]|-?(?:\d+\.?\d*|\.\d+)', caseSensitive: false)
        .allMatches(source)
        .map((match) => match.group(0)!)
        .toList(growable: false);
    final path = Path()..fillType = PathFillType.evenOdd;
    var command = 'M';
    var index = 0;
    while (index < tokens.length) {
      final token = tokens[index];
      if (RegExp(r'^[MLZ]$', caseSensitive: false).hasMatch(token)) {
        command = token.toUpperCase();
        index++;
        if (command == 'Z') path.close();
        continue;
      }
      if (index + 1 >= tokens.length) break;
      final x = double.parse(tokens[index++]);
      final y = double.parse(tokens[index++]);
      if (command == 'M') {
        path.moveTo(x, y);
        command = 'L';
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }
}

class ExploreGeography {
  const ExploreGeography({
    required this.boundaryYear,
    required this.source,
    required this.license,
    required this.note,
    required this.provinces,
    required this.districts,
  });

  final String boundaryYear;
  final String source;
  final String license;
  final String note;
  final List<ExploreBoundary> provinces;
  final List<ExploreBoundary> districts;

  factory ExploreGeography.fromMap(Map<String, dynamic> map) {
    if (map['version'] != 1) {
      throw const FormatException('Unsupported geographic reference version.');
    }
    final provinces = (map['provinces'] as List)
        .cast<Map<String, dynamic>>()
        .map(ExploreBoundary.fromMap)
        .toList(growable: false);
    final districts = (map['districts'] as List)
        .cast<Map<String, dynamic>>()
        .map(ExploreBoundary.fromMap)
        .toList(growable: false);
    if (provinces.isEmpty || districts.isEmpty) {
      throw const FormatException('Geographic reference has no boundaries.');
    }
    return ExploreGeography(
      boundaryYear: map['boundaryYear'] as String? ?? '',
      source: map['source'] as String? ?? '',
      license: map['license'] as String? ?? '',
      note: map['note'] as String? ?? '',
      provinces: provinces,
      districts: districts,
    );
  }
}
