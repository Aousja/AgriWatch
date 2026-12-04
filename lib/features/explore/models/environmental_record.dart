/// Provisional client vocabulary, independent of any future server JSON schema.
enum GeographicLevel { district, tehsil, settlement, field }

enum CoverageKind {
  directlyModeled,
  parentAreaEstimate,
  mappedOnly,
  unavailable,
}

enum EnvironmentalKind { observation, historical, forecast, prediction }

enum DataAvailability { available, stale, unavailable }

enum EnvironmentalIndicator {
  droughtRisk,
  spi,
  ndvi,
  soilMoisture,
  rainfall,
  temperature,
}

class GeographicIdentity {
  const GeographicIdentity({
    required this.id,
    required this.level,
    required this.catalogVersion,
  });
  final String id;
  final GeographicLevel level;
  final String catalogVersion;
}

/// Missing values remain null. Cache time is never an observation date.
/// Adapters must validate units, coverage and timestamps before construction.
class EnvironmentalRecord {
  EnvironmentalRecord({
    required this.location,
    required this.indicator,
    required this.kind,
    required this.availability,
    this.value,
    this.unit,
    this.source,
    this.periodStart,
    this.periodEnd,
    this.observedAt,
    this.issuedAt,
    this.validFrom,
    this.validTo,
    this.modelVersion,
    this.datasetVersion,
    this.cachedAt,
    this.unavailableReason,
    this.spatialResolution,
    this.uncertaintyDescription,
    this.coverage,
  }) {
    final hasData = availability != DataAvailability.unavailable;
    if (hasData &&
        (value == null ||
            !value!.isFinite ||
            unit == null ||
            unit!.trim().isEmpty ||
            source == null ||
            source!.trim().isEmpty)) {
      throw ArgumentError(
        'Available measurements require a finite value, unit and source.',
      );
    }
    if (!hasData && value != null) {
      throw ArgumentError('Unavailable measurements cannot contain a value.');
    }
    if (hasData &&
        (coverage == CoverageKind.mappedOnly ||
            coverage == CoverageKind.unavailable)) {
      throw ArgumentError(
        'Mapped-only or unavailable coverage cannot contain measurements.',
      );
    }
    if (hasData &&
        (kind == EnvironmentalKind.forecast ||
            kind == EnvironmentalKind.prediction)) {
      if (issuedAt == null ||
          validFrom == null ||
          validTo == null ||
          validTo!.isBefore(issuedAt!) ||
          validTo!.isBefore(validFrom!)) {
        throw ArgumentError(
          'Forecasts require an issue date and valid period.',
        );
      }
    } else if (hasData &&
        observedAt == null &&
        (periodStart == null || periodEnd == null)) {
      throw ArgumentError(
        'Observations require an observation date or period.',
      );
    }
    if (periodStart != null &&
        periodEnd != null &&
        periodEnd!.isBefore(periodStart!)) {
      throw ArgumentError('Observation period is reversed.');
    }
  }

  final GeographicIdentity location;
  final EnvironmentalIndicator indicator;
  final EnvironmentalKind kind;
  final DataAvailability availability;
  final double? value;
  final String? unit, source, modelVersion, datasetVersion, unavailableReason;
  final String? spatialResolution, uncertaintyDescription;
  final CoverageKind? coverage;
  final DateTime? observedAt,
      periodStart,
      periodEnd,
      issuedAt,
      validFrom,
      validTo,
      cachedAt;
  Duration? get forecastHorizon => issuedAt != null && validTo != null
      ? validTo!.difference(issuedAt!)
      : null;
}
