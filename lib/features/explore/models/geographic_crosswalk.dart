import 'environmental_record.dart';
export 'environmental_record.dart' show CoverageKind;

/// Reviewed mappings only. Names and Urdu labels are never scientific join keys.
class GeographicCrosswalkEntry {
  const GeographicCrosswalkEntry({
    required this.boundaryId,
    required this.boundaryCatalog,
    required this.target,
    required this.coverage,
    required this.reviewed,
  });
  final String boundaryId, boundaryCatalog;
  final GeographicIdentity target;
  final CoverageKind coverage;
  final bool reviewed;
}

class GeographicCrosswalk {
  GeographicCrosswalk(Iterable<GeographicCrosswalkEntry> entries)
    : _entries = List.unmodifiable(entries);
  final List<GeographicCrosswalkEntry> _entries;

  /// Split/merge ambiguity is deliberately unresolved rather than guessed.
  GeographicCrosswalkEntry? resolve(String catalog, String boundaryId) {
    final matches = _entries
        .where(
          (e) =>
              e.reviewed &&
              e.boundaryCatalog == catalog &&
              e.boundaryId == boundaryId,
        )
        .toList();
    return matches.length == 1 ? matches.single : null;
  }
}
