import 'package:flutter/foundation.dart';

@immutable
class IrrigationRoutine {
  const IrrigationRoutine({
    required this.fieldId,
    required this.lastIrrigationDate,
    required this.intervalDays,
    required this.method,
    required this.preferredTime,
  });

  final String fieldId;
  final DateTime lastIrrigationDate;
  final int intervalDays;
  final String method;
  final String preferredTime;

  DateTime nextPlannedDate({DateTime? from}) {
    if (intervalDays <= 0) {
      throw StateError('Watering interval must be greater than zero.');
    }
    final today = from ?? DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    var next = DateTime(
      lastIrrigationDate.year,
      lastIrrigationDate.month,
      lastIrrigationDate.day,
    ).add(Duration(days: intervalDays));
    while (next.isBefore(todayDate)) {
      next = next.add(Duration(days: intervalDays));
    }
    return next;
  }

  String get frequencyLabel => 'Every $intervalDays days';
}
