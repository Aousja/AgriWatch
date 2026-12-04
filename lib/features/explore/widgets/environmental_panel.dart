import 'package:flutter/material.dart';
import '../../../core/design/app_design.dart';
import '../models/environmental_record.dart';
import '../services/environmental_repository.dart';

/// Owns request lifetime. A changed district/tab gets a separate request;
/// FutureBuilder ignores completions from the preceding district.
class EnvironmentalPanel extends StatefulWidget {
  const EnvironmentalPanel({
    super.key,
    required this.repository,
    required this.location,
    required this.mode,
    required this.unavailable,
  });
  final EnvironmentalRepository repository;
  final GeographicIdentity location;
  final String mode;
  final Widget unavailable;
  @override
  State<EnvironmentalPanel> createState() => _EnvironmentalPanelState();
}

class _EnvironmentalPanelState extends State<EnvironmentalPanel> {
  late Future<List<EnvironmentalRecord>> _request = _load();
  Future<List<EnvironmentalRecord>> _load() {
    if (widget.mode == 'alerts') {
      return Future.error(const EnvironmentalServiceUnavailable());
    }
    final now = DateTime.now().toUtc();
    return switch (widget.mode) {
      'history' => widget.repository.history(
        widget.location,
        start: now.subtract(const Duration(days: 365)),
        end: now,
      ),
      'outlook' => widget.repository.forecasts(widget.location),
      _ => widget.repository.latest(widget.location),
    };
  }

  @override
  void didUpdateWidget(covariant EnvironmentalPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location.id != widget.location.id ||
        oldWidget.location.level != widget.location.level ||
        oldWidget.location.catalogVersion != widget.location.catalogVersion ||
        oldWidget.mode != widget.mode ||
        oldWidget.repository != widget.repository) {
      _request = _load();
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<EnvironmentalRecord>>(
    future: _request,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return Semantics(
          label: AppCopy.text(
            'Loading environmental records',
            'ماحولیاتی ریکارڈ لوڈ ہو رہا ہے',
          ),
          child: const Center(child: CircularProgressIndicator()),
        );
      }
      if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
        return Column(
          children: [
            widget.unavailable,
            if (snapshot.hasError &&
                snapshot.error is! EnvironmentalServiceUnavailable)
              Text(
                AppCopy.text(
                  'Records could not be loaded.',
                  'ریکارڈ لوڈ نہیں ہو سکا۔',
                ),
              ),
            TextButton(
              onPressed: () => setState(() => _request = _load()),
              child: Text(AppCopy.text('Retry', 'دوبارہ کوشش کریں')),
            ),
          ],
        );
      }
      // Never show records returned for a different geographic identity.
      final records = snapshot.data!
          .where(
            (r) =>
                r.location.id == widget.location.id &&
                r.location.level == widget.location.level &&
                r.location.catalogVersion == widget.location.catalogVersion,
          )
          .toList();
      if (records.isEmpty) return widget.unavailable;
      return Column(
        children: [
          for (final r in records)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _label(r.indicator),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      r.availability == DataAvailability.unavailable
                          ? AppCopy.text('Unavailable', 'دستیاب نہیں')
                          : '${r.value} ${r.unit}',
                      textDirection: TextDirection.ltr,
                    ),
                    Text('${AppCopy.text('Area', 'علاقہ')}: ${r.location.id}'),
                    if (r.source != null)
                      Text('${AppCopy.text('Source', 'ماخذ')}: ${r.source}'),
                    Text(_kind(r.kind)),
                    if (r.coverage != null)
                      Text(switch (r.coverage!) {
                        CoverageKind.directlyModeled => AppCopy.text(
                          'Directly modeled area',
                          'براہ راست ماڈل شدہ علاقہ',
                        ),
                        CoverageKind.parentAreaEstimate => AppCopy.text(
                          'Parent-area estimate',
                          'بڑے انتظامی علاقے کا تخمینہ',
                        ),
                        CoverageKind.mappedOnly => AppCopy.text(
                          'Mapped location only',
                          'صرف نقشے میں درج مقام',
                        ),
                        CoverageKind.unavailable => AppCopy.text(
                          'Coverage unavailable',
                          'کوریج دستیاب نہیں',
                        ),
                      }),
                    if (r.observedAt != null)
                      Text(
                        '${AppCopy.text('Observed', 'مشاہدہ')}: ${r.observedAt!.toIso8601String()}',
                      ),
                    if (r.periodStart != null)
                      Text(
                        '${r.periodStart!.toIso8601String()} – ${r.periodEnd?.toIso8601String() ?? ""}',
                        textDirection: TextDirection.ltr,
                      ),
                    if (r.issuedAt != null)
                      Text(
                        '${AppCopy.text('Issued', 'جاری کردہ')}: ${r.issuedAt!.toIso8601String()}',
                      ),
                    if (r.validFrom != null)
                      Text(
                        '${AppCopy.text('Valid period', 'مؤثر مدت')}: ${r.validFrom!.toIso8601String()} – ${r.validTo!.toIso8601String()}',
                      ),
                    if (r.modelVersion != null)
                      Text(
                        '${AppCopy.text('Model', 'ماڈل')}: ${r.modelVersion}',
                      ),
                    if (r.datasetVersion != null)
                      Text(
                        '${AppCopy.text('Dataset', 'ڈیٹا سیٹ')}: ${r.datasetVersion}',
                      ),
                    if (r.forecastHorizon != null)
                      Text(
                        '${AppCopy.text('Forecast horizon (hours)', 'پیش گوئی کی مدت (گھنٹے)')}: ${r.forecastHorizon!.inHours}',
                      ),
                    if (r.uncertaintyDescription != null)
                      Text(r.uncertaintyDescription!),
                    if (r.spatialResolution != null) Text(r.spatialResolution!),
                    if (r.availability == DataAvailability.stale ||
                        r.cachedAt != null)
                      Text(
                        AppCopy.text(
                          'Saved information; check observation dates.',
                          'محفوظ معلومات؛ مشاہدے کی تاریخ دیکھیں۔',
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
  String _label(EnvironmentalIndicator indicator) => switch (indicator) {
    EnvironmentalIndicator.droughtRisk => AppCopy.text(
      'Drought risk',
      'خشک سالی کا خطرہ',
    ),
    EnvironmentalIndicator.spi => AppCopy.text(
      'SPI rainfall index',
      'بارش کا اشاریہ SPI',
    ),
    EnvironmentalIndicator.ndvi => AppCopy.text(
      'Vegetation / NDVI',
      'سبزہ / NDVI',
    ),
    EnvironmentalIndicator.soilMoisture => AppCopy.text(
      'Soil moisture estimate',
      'مٹی کی نمی کا تخمینہ',
    ),
    EnvironmentalIndicator.rainfall => AppCopy.text('Rainfall', 'بارش'),
    EnvironmentalIndicator.temperature => AppCopy.text(
      'Temperature',
      'درجہ حرارت',
    ),
  };
  String _kind(EnvironmentalKind kind) => switch (kind) {
    EnvironmentalKind.observation => AppCopy.text('Observation', 'مشاہدہ'),
    EnvironmentalKind.historical => AppCopy.text(
      'Historical observation',
      'تاریخی مشاہدہ',
    ),
    EnvironmentalKind.forecast => AppCopy.text('Forecast', 'پیش گوئی'),
    EnvironmentalKind.prediction => AppCopy.text(
      'Model prediction',
      'ماڈل کی پیش گوئی',
    ),
  };
}
