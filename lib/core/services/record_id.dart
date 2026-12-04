import 'dart:math';

/// Durable 128-bit random identity. Widget debug keys are not database IDs.
String newRecordId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
