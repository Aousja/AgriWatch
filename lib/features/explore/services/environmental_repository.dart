import '../models/environmental_record.dart';

/// Client boundary only. Endpoint names and transport formats await agreement.
abstract interface class EnvironmentalRepository {
  Future<List<EnvironmentalRecord>> latest(GeographicIdentity location);
  Future<List<EnvironmentalRecord>> history(
    GeographicIdentity location, {
    required DateTime start,
    required DateTime end,
  });
  Future<List<EnvironmentalRecord>> forecasts(GeographicIdentity location);
}

/// Explicit integration failure; an empty list would falsely imply coverage.
class EnvironmentalServiceUnavailable implements Exception {
  const EnvironmentalServiceUnavailable();
}

class UnavailableEnvironmentalRepository implements EnvironmentalRepository {
  const UnavailableEnvironmentalRepository();
  @override
  Future<List<EnvironmentalRecord>> latest(GeographicIdentity location) async =>
      throw const EnvironmentalServiceUnavailable();
  @override
  Future<List<EnvironmentalRecord>> history(
    GeographicIdentity location, {
    required DateTime start,
    required DateTime end,
  }) async => throw const EnvironmentalServiceUnavailable();
  @override
  Future<List<EnvironmentalRecord>> forecasts(
    GeographicIdentity location,
  ) async => throw const EnvironmentalServiceUnavailable();
}
