import 'package:flutter/material.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_components.dart';
import '../../core/design/app_design.dart';
import '../../irrigation/api/locations.dart';
import '../explore/models/explore_geography.dart';
import '../profile/models/user_profile.dart';
import 'district_locator_map.dart';
import 'predictions_api.dart';

/// Roles that see the all-district predictions overview.
const predictionOverviewRoles = {'admin', 'pdma_officer', 'authority', 'ngo'};

String _t(String en, String ur) => AppCopy.text(en, ur);

String riskLabel(String level) => switch (level.toLowerCase()) {
  'severe' => _t('Severe', 'شدید'),
  'high' => _t('High', 'زیادہ'),
  'moderate' => _t('Moderate', 'درمیانہ'),
  _ => _t('Low', 'کم'),
};

Color riskColor(String level) => switch (level.toLowerCase()) {
  'severe' => AppColors.droughtExtreme,
  'high' => AppColors.droughtSevere,
  'moderate' => AppColors.droughtModerate,
  _ => AppColors.droughtNormal,
};

String _month(String? iso) {
  if (iso == null || iso.length < 7) return iso ?? '';
  final month = int.tryParse(iso.substring(5, 7)) ?? 1;
  const en = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  const ur = [
    'جنوری',
    'فروری',
    'مارچ',
    'اپریل',
    'مئی',
    'جون',
    'جولائی',
    'اگست',
    'ستمبر',
    'اکتوبر',
    'نومبر',
    'دسمبر',
  ];
  return '${(AppCopy.isUrdu ? ur : en)[(month - 1).clamp(0, 11)]} ${iso.substring(0, 4)}';
}

class RiskBadge extends StatelessWidget {
  const RiskBadge(this.level, {super.key});
  final String level;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: riskColor(level),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      riskLabel(level),
      style: const TextStyle(
        color: AppColors.ink,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Text(
      text,
      style: const TextStyle(color: AppColors.inkSoft, fontSize: 12),
    ),
  );
}

/// Loading / error / content for one future, with retry.
class _Async<T> extends StatelessWidget {
  const _Async({
    required this.future,
    required this.builder,
    required this.onRetry,
  });
  final Future<T>? future;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, snap) {
      if (future == null) return const SizedBox.shrink();
      if (snap.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (snap.hasError) {
        return AppCard(
          color: AppColors.clayPale,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                snap.error is PredictionFailure
                    ? snap.error.toString()
                    : _t('Something went wrong.', 'کچھ غلط ہو گیا۔'),
              ),
              TextButton(
                onPressed: onRetry,
                child: Text(_t('Try again', 'دوبارہ کوشش کریں')),
              ),
            ],
          ),
        );
      }
      return builder(snap.data as T);
    },
  );
}

/// Bottom sheet with a searchable list of district names.
Future<String?> pickDistrict(BuildContext context, List<String> names) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _DistrictSheet(names: names),
    );

class _DistrictSheet extends StatefulWidget {
  const _DistrictSheet({required this.names});
  final List<String> names;
  @override
  State<_DistrictSheet> createState() => _DistrictSheetState();
}

class _DistrictSheetState extends State<_DistrictSheet> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final shown = widget.names
        .where((n) => n.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: _t('Search district', 'ضلع تلاش کریں'),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: shown.length,
                itemBuilder: (_, i) => ListTile(
                  title: Text(shown[i]),
                  onTap: () => Navigator.pop(context, shown[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DistrictButton extends StatelessWidget {
  const _DistrictButton({required this.district, required this.onTap});
  final String? district;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    child: Row(
      children: [
        const Icon(Icons.place_outlined, color: AppColors.green),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            district ?? _t('Choose a district', 'ضلع منتخب کریں'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        Text(
          _t('Change', 'تبدیل کریں'),
          style: const TextStyle(color: AppColors.green),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------- hub

class PredictionsHubScreen extends StatelessWidget {
  const PredictionsHubScreen({
    super.key,
    this.profile,
    this.api,
    this.yields,
    this.crop,
  });
  final UserProfile? profile;
  final DroughtApi? api;
  final YieldRepository? yields;

  /// The farmer's crop (e.g. the active field), highlighted in yield risk.
  final String? crop;

  @override
  Widget build(BuildContext context) {
    final district = profile?.district;
    final api = this.api ?? DroughtApi();
    Widget card(IconData icon, String title, String subtitle, Widget screen) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => screen)),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.greenPale,
                  child: Icon(icon, color: AppColors.green),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: const TextStyle(color: AppColors.inkSoft),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        );
    return Scaffold(
      backgroundColor: AppDesign.canvas,
      appBar: AppBar(title: Text(_t('AI predictions', 'اے آئی پیشگوئیاں'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          card(
            Icons.water_drop_outlined,
            _t('Drought prediction', 'خشک سالی کی پیشگوئی'),
            _t(
              'Next month’s drought chance for a district.',
              'کسی ضلع میں اگلے ماہ خشک سالی کا امکان۔',
            ),
            DroughtPredictionScreen(api: api, initialDistrict: district),
          ),
          card(
            Icons.grass_outlined,
            _t('Yield risk', 'پیداوار کا خطرہ'),
            _t(
              'This year’s estimated yield against the usual.',
              'اس سال کی متوقع پیداوار معمول کے مقابلے میں۔',
            ),
            YieldRiskScreen(
              repository: yields,
              initialDistrict: district,
              crop: crop,
            ),
          ),
          card(
            Icons.eco_outlined,
            _t('Crop recommendations', 'فصل کے مشورے'),
            _t(
              'What to watch in your fields this month.',
              'اس ماہ اپنے کھیتوں میں کس چیز پر نظر رکھیں۔',
            ),
            CropRecommendationsScreen(api: api, initialDistrict: district),
          ),
          if (predictionOverviewRoles.contains(profile?.role))
            card(
              Icons.bar_chart,
              _t('Predictions overview', 'پیشگوئیوں کا جائزہ'),
              _t(
                'All districts ranked by drought chance.',
                'تمام اضلاع خشک سالی کے امکان کے لحاظ سے۔',
              ),
              PredictionsOverviewScreen(api: api),
            ),
          _Note(
            _t(
              'Research models. Not an official alert: follow PDMA/NDMA warnings.',
              'تحقیقی ماڈل۔ سرکاری انتباہ نہیں: پی ڈی ایم اے/این ڈی ایم اے کی ہدایات پر عمل کریں۔',
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- drought

class DroughtPredictionScreen extends StatefulWidget {
  const DroughtPredictionScreen({
    super.key,
    required this.api,
    this.initialDistrict,
    this.geographyLoader,
  });
  final DroughtApi api;
  final String? initialDistrict;

  /// Map shapes; defaults to the bundled Pakistan districts (tests inject).
  final Future<ExploreGeography> Function()? geographyLoader;
  @override
  State<DroughtPredictionScreen> createState() =>
      _DroughtPredictionScreenState();
}

class _DroughtPredictionScreenState extends State<DroughtPredictionScreen> {
  String? _district;
  Future<(DroughtPrediction, List<DroughtHistoryPoint>)>? _load;

  @override
  void initState() {
    super.initState();
    _select(widget.initialDistrict);
  }

  void _select(String? district) {
    if (district == null || district.trim().isEmpty) return;
    setState(() {
      _district = district;
      _load = () async {
        final prediction = await widget.api.predict(district);
        List<DroughtHistoryPoint> history;
        try {
          history = await widget.api.history(district);
        } on PredictionFailure {
          history = const [];
        }
        return (prediction, history);
      }();
    });
  }

  Future<void> _choose() async {
    try {
      final names = await widget.api.districts();
      if (!mounted) return;
      _select(await pickDistrict(context, names));
    } on PredictionFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppDesign.canvas,
    appBar: AppBar(
      title: Text(_t('Live drought predictions', 'خشک سالی کی تازہ پیشگوئیاں')),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _DistrictButton(district: _district, onTap: _choose),
        const SizedBox(height: 14),
        _Async<(DroughtPrediction, List<DroughtHistoryPoint>)>(
          future: _load,
          onRetry: () => _select(_district),
          builder: (data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: DistrictLocatorMap(
                  key: ValueKey(data.$1.district),
                  district: data.$1.district,
                  color: riskColor(data.$1.riskLevel),
                  loader: widget.geographyLoader,
                ),
              ),
              const SizedBox(height: 14),
              DroughtPredictionView(prediction: data.$1, history: data.$2),
              const SizedBox(height: 16),
              AppSectionHeader(
                title: _t('What to do this month', 'اس ماہ کیا کریں'),
              ),
              const SizedBox(height: 8),
              for (final tip in cropGuidance(data.$1, urdu: AppCopy.isUrdu))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: AppColors.green,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(tip)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class DroughtPredictionView extends StatelessWidget {
  const DroughtPredictionView({
    super.key,
    required this.prediction,
    this.history = const [],
  });
  final DroughtPrediction prediction;
  final List<DroughtHistoryPoint> history;

  @override
  Widget build(BuildContext context) {
    final e = prediction.environment;
    String n(double? v, int digits, [String unit = '']) =>
        v == null ? '—' : '${v.toStringAsFixed(digits)}$unit';
    final metrics = [
      (_t('Rain this month', 'اس ماہ بارش'), n(e.rainfallMm, 0, ' mm')),
      (_t('Rain, 3 months', 'بارش، 3 ماہ'), n(e.rainfall3MonthMm, 0, ' mm')),
      (
        _t('Soil moisture', 'مٹی کی نمی'),
        n(e.soilMoisture == null ? null : e.soilMoisture! * 100, 1, '%'),
      ),
      (_t('Vegetation (NDVI)', 'سبزہ (NDVI)'), n(e.ndvi, 2)),
      (_t('Temperature', 'درجہ حرارت'), n(e.temperatureC, 1, '°C')),
      (_t('Rain index (SPI-3)', 'بارش اشاریہ (SPI-3)'), e.spiStatus ?? '—'),
    ];
    final recent = history.length > 12
        ? history.sublist(history.length - 12)
        : history;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          color: riskColor(prediction.riskLevel).withValues(alpha: 0.35),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${prediction.district}, ${prediction.province}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  RiskBadge(prediction.riskLevel),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${prediction.probabilityPercent.toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: AppColors.greenDark,
                ),
              ),
              Text(
                _t(
                  'chance of drought in ${_month(prediction.predictionFor)}',
                  '${_month(prediction.predictionFor)} میں خشک سالی کا امکان',
                ),
              ),
              if (prediction.warning) ...[
                const SizedBox(height: 8),
                Text(
                  _t(
                    'Drought warning for this district.',
                    'اس ضلع کے لیے خشک سالی کا انتباہ۔',
                  ),
                  style: const TextStyle(
                    color: AppColors.clay,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppSectionHeader(title: _t('Conditions now', 'موجودہ حالات')),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final m in metrics)
              SizedBox(
                width: 150,
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.$1,
                        style: const TextStyle(
                          color: AppColors.inkSoft,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        m.$2,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 16),
          AppSectionHeader(title: _t('Past predictions', 'پچھلی پیشگوئیاں')),
          const SizedBox(height: 8),
          for (final h in recent.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      _month(h.month),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (h.probabilityPercent / 100).clamp(0, 1),
                      minHeight: 8,
                      color: riskColor(h.riskLevel),
                      backgroundColor: AppColors.line,
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${h.probabilityPercent.toStringAsFixed(0)}%',
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
            ),
        ],
        _Note(
          _t(
            'Data month ${_month(prediction.dataDate)}. Research model, not an official alert.',
            'ڈیٹا کا مہینہ ${_month(prediction.dataDate)}۔ تحقیقی ماڈل، سرکاری انتباہ نہیں۔',
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- yield

class YieldRiskScreen extends StatefulWidget {
  const YieldRiskScreen({
    super.key,
    this.repository,
    this.catalog,
    this.initialDistrict,
    this.crop,
  });
  final YieldRepository? repository;

  /// Pipeline districts (loc_id); defaults to [DistrictCatalog.load].
  final Future<DistrictCatalog> Function()? catalog;
  final String? initialDistrict;
  final String? crop;
  @override
  State<YieldRiskScreen> createState() => _YieldRiskScreenState();
}

class _YieldRiskScreenState extends State<YieldRiskScreen> {
  late final YieldRepository _repo = widget.repository ?? YieldRepository();
  late final Future<DistrictCatalog> _catalog =
      (widget.catalog ?? DistrictCatalog.load)();
  District? _district;
  Future<List<YieldEstimate>>? _load;

  @override
  void initState() {
    super.initState();
    _catalog.then((c) {
      final d = c.byName(widget.initialDistrict);
      if (d != null && mounted) _select(d);
    }, onError: (_) {});
  }

  void _select(District? district) {
    if (district == null) return;
    setState(() {
      _district = district;
      _load = _repo.latest(district.id);
    });
  }

  Future<void> _choose() async {
    try {
      final catalog = await _catalog;
      if (!mounted) return;
      final name = await pickDistrict(
        context,
        [for (final d in catalog.districts) d.name]..sort(),
      );
      _select(catalog.byName(name));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t('Could not load districts.', 'اضلاع لوڈ نہیں ہو سکے۔'),
            ),
          ),
        );
      }
    }
  }

  bool _isMine(YieldEstimate e) {
    final crop = widget.crop?.trim().toLowerCase();
    return crop != null &&
        crop.isNotEmpty &&
        e.cropName.toLowerCase().contains(crop);
  }

  String _method(YieldEstimate e) => switch (e.method) {
    'AI_ENSEMBLE' => _t('AI estimate', 'اے آئی اندازہ'),
    'DISTRICT_HISTORY' => _t('Usual yield here', 'یہاں کی معمول کی پیداوار'),
    _ => _t('Pakistan-wide usual yield', 'ملکی معمول کی پیداوار'),
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppDesign.canvas,
    appBar: AppBar(title: Text(_t('Yield risk', 'پیداوار کا خطرہ'))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _DistrictButton(district: _district?.name, onTap: _choose),
        const SizedBox(height: 14),
        _Async<List<YieldEstimate>>(
          future: _load,
          onRetry: () => _select(_district),
          builder: (rows) {
            if (rows.isEmpty) {
              return AppCard(
                child: Text(
                  _t(
                    'No yield estimates for this district yet.',
                    'اس ضلع کے لیے ابھی پیداوار کے اندازے موجود نہیں۔',
                  ),
                ),
              );
            }
            final sorted = [...rows]
              ..sort((a, b) => (_isMine(b) ? 1 : 0) - (_isMine(a) ? 1 : 0));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final e in sorted)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      color: _isMine(e)
                          ? AppColors.greenPale
                          : AppColors.surface,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  e.cropName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              if (e.belowUsual)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.clayPale,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _t('Below usual', 'معمول سے کم'),
                                    style: const TextStyle(
                                      color: AppColors.clay,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            e.predictedMaundsPerAcre == null
                                ? '—'
                                : _t(
                                    '${e.predictedMaundsPerAcre!.toStringAsFixed(1)} maunds per acre',
                                    '${e.predictedMaundsPerAcre!.toStringAsFixed(1)} من فی ایکڑ',
                                  ),
                            style: const TextStyle(
                              fontSize: 18,
                              color: AppColors.greenDark,
                            ),
                          ),
                          if (e.changeVsUsualPct != null)
                            Text(
                              _t(
                                '${e.changeVsUsualPct! >= 0 ? '+' : ''}${e.changeVsUsualPct!.toStringAsFixed(0)}% vs usual',
                                'معمول کے مقابلے میں ${e.changeVsUsualPct! >= 0 ? '+' : ''}${e.changeVsUsualPct!.toStringAsFixed(0)}%',
                              ),
                            ),
                          Text(
                            _method(e),
                            style: const TextStyle(
                              color: AppColors.inkSoft,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        _Note(
          _t(
            'Experimental yearly estimates (district level, research model Yield V1).',
            'تجرباتی سالانہ اندازے (ضلعی سطح، تحقیقی ماڈل Yield V1)۔',
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------- crop recommendations

class CropRecommendationsScreen extends StatefulWidget {
  const CropRecommendationsScreen({
    super.key,
    required this.api,
    this.initialDistrict,
  });
  final DroughtApi api;
  final String? initialDistrict;
  @override
  State<CropRecommendationsScreen> createState() =>
      _CropRecommendationsScreenState();
}

class _CropRecommendationsScreenState extends State<CropRecommendationsScreen> {
  String? _district;
  Future<DroughtPrediction>? _load;

  @override
  void initState() {
    super.initState();
    _select(widget.initialDistrict);
  }

  void _select(String? district) {
    if (district == null || district.trim().isEmpty) return;
    setState(() {
      _district = district;
      _load = widget.api.predict(district);
    });
  }

  Future<void> _choose() async {
    try {
      final names = await widget.api.districts();
      if (!mounted) return;
      _select(await pickDistrict(context, names));
    } on PredictionFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppDesign.canvas,
    appBar: AppBar(title: Text(_t('Crop recommendations', 'فصل کے مشورے'))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _DistrictButton(district: _district, onTap: _choose),
        const SizedBox(height: 14),
        _Async<DroughtPrediction>(
          future: _load,
          onRetry: () => _select(_district),
          builder: (p) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _t(
                          'Drought chance next month: ${p.probabilityPercent.toStringAsFixed(0)}%',
                          'اگلے ماہ خشک سالی کا امکان: ${p.probabilityPercent.toStringAsFixed(0)}%',
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    RiskBadge(p.riskLevel),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppSectionHeader(title: _t('What to do', 'کیا کریں')),
              const SizedBox(height: 8),
              for (final tip in cropGuidance(p, urdu: AppCopy.isUrdu))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: AppColors.green,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(tip)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        _Note(
          _t(
            'Guidance from district satellite data and the drought model. Ask the crop advisor for crop-specific help.',
            'ضلعی سیٹلائٹ ڈیٹا اور خشک سالی ماڈل پر مبنی رہنمائی۔ فصل کے لحاظ سے مدد کے لیے فصلوں کے مشیر سے پوچھیں۔',
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------- overview (officers / admins)

class PredictionsOverviewScreen extends StatefulWidget {
  const PredictionsOverviewScreen({super.key, required this.api});
  final DroughtApi api;
  @override
  State<PredictionsOverviewScreen> createState() =>
      _PredictionsOverviewScreenState();
}

class _PredictionsOverviewScreenState extends State<PredictionsOverviewScreen> {
  late Future<List<DroughtPrediction>> _load = widget.api.compare();
  String? _province;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppDesign.canvas,
    appBar: AppBar(
      title: Text(_t('Predictions overview', 'پیشگوئیوں کا جائزہ')),
    ),
    body: _Async<List<DroughtPrediction>>(
      future: _load,
      onRetry: () => setState(() => _load = widget.api.compare()),
      builder: (all) {
        final provinces = {for (final p in all) p.province}.toList()..sort();
        final rows = _province == null
            ? all
            : all.where((p) => p.province == _province).toList();
        final counts = <String, int>{};
        for (final p in rows) {
          counts[p.riskLevel] = (counts[p.riskLevel] ?? 0) + 1;
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final level in ['Severe', 'High', 'Moderate', 'Low'])
                  Chip(
                    backgroundColor: riskColor(level),
                    label: Text('${riskLabel(level)}: ${counts[level] ?? 0}'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final p in [null, ...provinces])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: ChoiceChip(
                        label: Text(p ?? _t('All', 'سب')),
                        selected: _province == p,
                        onSelected: (_) => setState(() => _province = p),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (final p in rows)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(p.district),
                subtitle: Text(p.province),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${p.probabilityPercent.toStringAsFixed(0)}%',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 8),
                    RiskBadge(p.riskLevel),
                  ],
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DroughtPredictionScreen(
                      api: widget.api,
                      initialDistrict: p.district,
                    ),
                  ),
                ),
              ),
            _Note(
              _t(
                'Data month ${_month(all.isEmpty ? null : all.first.dataDate)}. Research model, not an official alert.',
                'ڈیٹا کا مہینہ ${_month(all.isEmpty ? null : all.first.dataDate)}۔ تحقیقی ماڈل، سرکاری انتباہ نہیں۔',
              ),
            ),
          ],
        );
      },
    ),
  );
}

// ---------------------------------------------------------------- home card

/// Home card: the live drought prediction for the farmer's district. Tapping
/// opens [DroughtPredictionScreen] (map, overview, history, guidance).
class LiveDroughtCard extends StatefulWidget {
  const LiveDroughtCard({super.key, this.district, this.api});
  final String? district;
  final DroughtApi? api;
  @override
  State<LiveDroughtCard> createState() => _LiveDroughtCardState();
}

class _LiveDroughtCardState extends State<LiveDroughtCard> {
  late final DroughtApi _api = widget.api ?? DroughtApi();
  Future<DroughtPrediction>? _load;
  bool _failed = false;

  String? get _district {
    final d = widget.district?.trim();
    return d == null || d.isEmpty ? null : d;
  }

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(LiveDroughtCard old) {
    super.didUpdateWidget(old);
    if (old.district != widget.district) _fetch();
  }

  void _fetch() {
    final d = _district;
    _failed = false;
    final load = d == null ? null : _api.predict(d);
    load?.then(
      (_) {},
      onError: (Object _) {
        _failed = true;
      },
    );
    _load = load;
  }

  Future<void> _open() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            DroughtPredictionScreen(api: _api, initialDistrict: _district),
      ),
    );
    // A failed card reloads when the farmer comes back (e.g. network restored).
    if (mounted && _failed) setState(_fetch);
  }

  @override
  Widget build(BuildContext context) {
    const soft = Color(0xFFD3DECC);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _open,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            color: AppColors.greenDark,
            image: const DecorationImage(
              image: AssetImage('assets/images/wheat-field.jpg'),
              fit: BoxFit.cover,
              opacity: .22,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: FutureBuilder<DroughtPrediction>(
            future: _load,
            builder: (context, snapshot) {
              final p = snapshot.data;
              final loading =
                  _load != null &&
                  snapshot.connectionState != ConnectionState.done;
              final String message;
              if (_district == null) {
                message = _t(
                  'Add your district in Profile to see its drought prediction.',
                  'خشک سالی کی پیشگوئی دیکھنے کے لیے پروفائل میں اپنا ضلع شامل کریں۔',
                );
              } else if (loading) {
                message = _t(
                  'Loading the prediction for $_district…',
                  '$_district کی پیشگوئی لوڈ ہو رہی ہے…',
                );
              } else if (p == null) {
                message = _t(
                  'Could not load the prediction for $_district. Tap to try again.',
                  '$_district کی پیشگوئی لوڈ نہیں ہو سکی۔ دوبارہ کوشش کے لیے ٹیپ کریں۔',
                );
              } else {
                message = _t(
                  'chance of drought in ${_month(p.predictionFor)} · ${p.district}',
                  '${_month(p.predictionFor)} میں خشک سالی کا امکان · ${p.district}',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.radar, color: soft, size: 17),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          _t(
                            'LIVE DROUGHT PREDICTIONS',
                            'خشک سالی کی تازہ پیشگوئیاں',
                          ),
                          style: TextStyle(
                            color: soft,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: AppCopy.isUrdu ? 0 : 1.2,
                          ),
                        ),
                      ),
                      if (p != null) RiskBadge(p.riskLevel),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (p != null)
                    Text(
                      '${p.probabilityPercent.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: LinearProgressIndicator(
                        color: Colors.white,
                        backgroundColor: Color(0x33FFFFFF),
                      ),
                    ),
                  Text(
                    message,
                    style: const TextStyle(color: soft, height: 1.35),
                  ),
                  if (p != null && p.warning) ...[
                    const SizedBox(height: 6),
                    Text(
                      _t(
                        'Drought warning for this district.',
                        'اس ضلع کے لیے خشک سالی کا انتباہ۔',
                      ),
                      style: const TextStyle(
                        color: Color(0xFFFFD7C2),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _t('Map and details', 'نقشہ اور تفصیل'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          AppCopy.isUrdu
                              ? Icons.chevron_left
                              : Icons.chevron_right,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
