import 'package:flutter/foundation.dart';

@immutable
class FarmField {
  const FarmField({
    required this.id,
    required this.name,
    required this.crop,
    required this.areaAcres,
  });

  final String id;
  final String name;
  final String crop;
  final double? areaAcres;

  String get acreageLabel => areaAcres == null
      ? '—'
      : areaAcres == areaAcres!.roundToDouble()
      ? areaAcres!.toStringAsFixed(0)
      : areaAcres.toString();
}
