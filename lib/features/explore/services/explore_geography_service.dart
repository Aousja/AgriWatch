import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/explore_geography.dart';

class ExploreGeographyService {
  const ExploreGeographyService();

  static const _assetPath = 'assets/data/pakistan-geography.json';

  Future<ExploreGeography> load() async {
    final source = await rootBundle.loadString(_assetPath);
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Geographic reference is invalid.');
    }
    return ExploreGeography.fromMap(decoded);
  }
}
