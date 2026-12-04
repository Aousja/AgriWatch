import 'package:flutter/foundation.dart';

enum IrrigationEventStatus { planned, completed, skipped }

@immutable
class IrrigationEvent {
  const IrrigationEvent({
    required this.id,
    required this.fieldId,
    required this.date,
    required this.time,
    required this.method,
    required this.status,
  });

  final String id;
  final String fieldId;
  final DateTime date;
  final String time;
  final String method;
  final IrrigationEventStatus status;

  IrrigationEvent copyWith({
    DateTime? date,
    String? time,
    String? method,
    IrrigationEventStatus? status,
  }) => IrrigationEvent(
    id: id,
    fieldId: fieldId,
    date: date ?? this.date,
    time: time ?? this.time,
    method: method ?? this.method,
    status: status ?? this.status,
  );
}
