import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// The AgriWatch drought model API, the same one the website uses
/// (AgriWatch_web/src/services/droughtService.js).
const droughtApiUrl = String.fromEnvironment(
  'DROUGHT_API_URL',
  defaultValue: 'https://agri-watch-backend.vercel.app',
);

class PredictionFailure implements Exception {
  const PredictionFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

double? _d(Object? value) => value is num ? value.toDouble() : null;

class EnvironmentalData {
  const EnvironmentalData({
    this.rainfallMm,
    this.rainfall3MonthMm,
    this.spi3,
    this.spiStatus,
    this.soilMoisture,
    this.ndvi,
    this.temperatureC,
  });

  factory EnvironmentalData.fromJson(Map<String, dynamic>? j) =>
      EnvironmentalData(
        rainfallMm: _d(j?['rainfall_mm']),
        rainfall3MonthMm: _d(j?['rainfall_3month']),
        spi3: _d(j?['spi3']),
        spiStatus: j?['spi_status'] as String?,
        soilMoisture: _d(j?['soil_moisture']),
        ndvi: _d(j?['ndvi']),
        temperatureC: _d(j?['temperature_c']),
      );

  final double? rainfallMm;
  final double? rainfall3MonthMm;
  final double? spi3;
  final String? spiStatus;

  /// Volumetric fraction (0–1).
  final double? soilMoisture;
  final double? ndvi;
  final double? temperatureC;
}

/// Next-month drought prediction for one district.
class DroughtPrediction {
  const DroughtPrediction({
    required this.district,
    required this.province,
    required this.probabilityPercent,
    required this.riskLevel,
    required this.status,
    required this.warning,
    this.dataDate,
    this.predictionFor,
    this.environment = const EnvironmentalData(),
  });

  factory DroughtPrediction.fromJson(Map<String, dynamic> j) {
    final env = j['environmental_data'];
    return DroughtPrediction(
      district: j['district'] as String? ?? '',
      province: j['province'] as String? ?? '',
      probabilityPercent:
          _d(j['drought_probability_percent']) ??
          (_d(j['drought_probability']) ?? 0) * 100,
      riskLevel: j['risk_level'] as String? ?? 'Low',
      status: j['prediction_status'] as String? ?? '',
      warning: (j['predicted_drought'] as num?) == 1,
      dataDate: j['data_date'] as String?,
      predictionFor: j['prediction_for_date'] as String?,
      environment: EnvironmentalData.fromJson(
        env is Map ? Map<String, dynamic>.from(env) : null,
      ),
    );
  }

  final String district;
  final String province;
  final double probabilityPercent;

  /// Low · Moderate · High · Severe (model classes).
  final String riskLevel;
  final String status;
  final bool warning;
  final String? dataDate;
  final String? predictionFor;
  final EnvironmentalData environment;
}

class DroughtHistoryPoint {
  const DroughtHistoryPoint(
    this.month,
    this.probabilityPercent,
    this.riskLevel,
  );
  final String month;
  final double probabilityPercent;
  final String riskLevel;
}

class DroughtApi {
  DroughtApi({http.Client? client, this.baseUrl = droughtApiUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  Future<Map<String, dynamic>> _get(String path) async {
    final http.Response response;
    try {
      response = await _client
          .get(Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}$path'))
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const PredictionFailure(
        'Could not reach the drought model. Check your connection.',
      );
    }
    Object? data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      data = null;
    }
    final map = data is Map ? Map<String, dynamic>.from(data) : null;
    if (response.statusCode != 200 || map == null || map['success'] == false) {
      throw PredictionFailure(
        (map?['detail'] ??
                map?['error'] ??
                'No prediction for this district yet.')
            .toString(),
      );
    }
    return map;
  }

  Future<List<String>> districts() async {
    final data = await _get('/districts');
    return [
      for (final d in data['districts'] as List? ?? const [])
        if (d is Map && d['district'] is String) d['district'] as String,
    ];
  }

  Future<DroughtPrediction> predict(String district) async =>
      DroughtPrediction.fromJson(
        await _get('/predict-district/${Uri.encodeComponent(district)}'),
      );

  Future<List<DroughtHistoryPoint>> history(String district) async {
    final data = await _get(
      '/district-history/${Uri.encodeComponent(district)}',
    );
    return [
      for (final row in data['history'] as List? ?? const [])
        if (row is Map)
          DroughtHistoryPoint(
            (row['prediction_for_date'] ?? row['date'] ?? '').toString(),
            _d(row['drought_probability_percent']) ??
                (_d(row['drought_probability']) ?? 0) * 100,
            row['risk_level'] as String? ?? '',
          ),
    ];
  }

  /// Every district's latest prediction, highest probability first.
  Future<List<DroughtPrediction>> compare() async {
    final data = await _get('/compare-districts');
    final rows = [
      for (final row in data['districts'] as List? ?? const [])
        if (row is Map)
          DroughtPrediction.fromJson(Map<String, dynamic>.from(row)),
    ];
    rows.sort((a, b) => b.probabilityPercent.compareTo(a.probabilityPercent));
    return rows;
  }
}

/// One crop's yearly estimate from `public.yield_forecasts` (research model;
/// the same rows the website's Yield risk page shows).
class YieldEstimate {
  const YieldEstimate({
    required this.cropName,
    required this.method,
    this.predictedTHa,
    this.usualTHa,
    this.usualLowTHa,
    this.usualHighTHa,
    this.changeVsUsualPct,
    this.targetPeriodEnd,
  });

  factory YieldEstimate.fromJson(Map<String, dynamic> j) => YieldEstimate(
    cropName: j['crop_name'] as String? ?? '',
    method: j['method'] as String? ?? '',
    predictedTHa: _d(j['predicted_t_ha']),
    usualTHa: _d(j['usual_t_ha']),
    usualLowTHa: _d(j['usual_low_t_ha']),
    usualHighTHa: _d(j['usual_high_t_ha']),
    changeVsUsualPct: _d(j['change_vs_usual_pct']),
    targetPeriodEnd: j['target_period_end'] as String?,
  );

  /// 1 t/ha = 10.12 maunds (40 kg) per acre.
  static const maundsPerAcrePerTHa = 1000 / 2.4710538 / 40;

  final String cropName;

  /// AI_ENSEMBLE · DISTRICT_HISTORY · NATIONAL_HISTORY
  final String method;
  final double? predictedTHa;
  final double? usualTHa;
  final double? usualLowTHa;
  final double? usualHighTHa;
  final double? changeVsUsualPct;
  final String? targetPeriodEnd;

  bool get isAi => method == 'AI_ENSEMBLE';
  double? get predictedMaundsPerAcre =>
      predictedTHa == null ? null : predictedTHa! * maundsPerAcrePerTHa;

  /// Below the usual range is a yield risk.
  bool get belowUsual =>
      predictedTHa != null &&
      usualLowTHa != null &&
      predictedTHa! < usualLowTHa!;
}

typedef YieldQuery = Future<List<Map<String, dynamic>>> Function(String locId);

class YieldRepository {
  YieldRepository({YieldQuery? query}) : _query = query ?? _supabaseQuery;

  final YieldQuery _query;

  static const _columns =
      'crop_name,issue_date,target_period_end,predicted_t_ha,usual_t_ha,'
      'usual_low_t_ha,usual_high_t_ha,change_vs_usual_pct,method';

  static Future<List<Map<String, dynamic>>> _supabaseQuery(String locId) async {
    final client = Supabase.instance.client;
    final latest = await client
        .from('yield_forecasts')
        .select('issue_date')
        .eq('loc_id', locId)
        .order('issue_date', ascending: false)
        .limit(1);
    if (latest.isEmpty) return const [];
    final rows = await client
        .from('yield_forecasts')
        .select(_columns)
        .eq('loc_id', locId)
        .eq('issue_date', latest.first['issue_date'] as Object);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Latest issue for a district: AI estimates first, then by crop name.
  Future<List<YieldEstimate>> latest(String locId) async {
    try {
      final rows = (await _query(locId)).map(YieldEstimate.fromJson).toList()
        ..sort((a, b) {
          if (a.isAi != b.isAi) return a.isAi ? -1 : 1;
          return a.cropName.compareTo(b.cropName);
        });
      return rows;
    } on PredictionFailure {
      rethrow;
    } catch (_) {
      throw const PredictionFailure('Could not load yield estimates.');
    }
  }
}

/// Field guidance from a district prediction: the same rules and wording as
/// the website's Crop recommendations page (`guidance()` in
/// CropRecommendations.jsx).
List<String> cropGuidance(DroughtPrediction p, {required bool urdu}) {
  String t(String en, String ur) => urdu ? ur : en;
  final e = p.environment;
  final soil = e.soilMoisture ?? 0;
  final rain = e.rainfallMm ?? 0;
  final ndvi = e.ndvi ?? 0;
  final soilValue = (soil * 100).toStringAsFixed(1);
  final rainValue = rain.toStringAsFixed(1);
  final ndviValue = ndvi.toStringAsFixed(3);
  return [
    if (p.probabilityPercent >= 60)
      t(
        'Drought risk is elevated. Monitor this field closely and reduce avoidable water losses.',
        'خشک سالی کا خطرہ زیادہ ہے۔ اس کھیت کی قریب سے نگرانی کریں اور پانی کے غیر ضروری نقصان کو کم کریں۔',
      )
    else if (p.probabilityPercent >= 30)
      t(
        'Drought risk is moderate. Continue regular field and moisture monitoring.',
        'خشک سالی کا خطرہ درمیانہ ہے۔ کھیت اور مٹی کی نمی کی باقاعدہ نگرانی جاری رکھیں۔',
      )
    else
      t(
        'Current drought risk is relatively low. Continue normal field monitoring.',
        'موجودہ خشک سالی کا خطرہ کم ہے۔ معمول کی کھیت نگرانی جاری رکھیں۔',
      ),
    soil < 0.15
        ? t(
            'District soil moisture is low ($soilValue%). Prioritize moisture conservation.',
            'ضلع میں مٹی کی نمی کم ہے ($soilValue%)۔ نمی محفوظ رکھنے کو ترجیح دیں۔',
          )
        : t(
            'District soil moisture is $soilValue%. Check field conditions before irrigation.',
            'ضلع میں مٹی کی نمی $soilValue% ہے۔ آبپاشی سے پہلے کھیت کی حالت دیکھیں۔',
          ),
    rain < 20
        ? t(
            'Recent rainfall is low ($rainValue mm). Do not rely on rainfall alone for field water availability.',
            'حالیہ بارش کم ہے ($rainValue ملی میٹر)۔ کھیت کے پانی کے لیے صرف بارش پر انحصار نہ کریں۔',
          )
        : t(
            'Recent rainfall is $rainValue mm. Consider this before additional irrigation.',
            'حالیہ بارش $rainValue ملی میٹر ہے۔ مزید آبپاشی سے پہلے اسے مدِنظر رکھیں۔',
          ),
    ndvi < 0.25
        ? t(
            'NDVI is $ndviValue, indicating possible vegetation stress in the district.',
            'NDVI $ndviValue ہے، جو ضلع میں سبزے/فصل پر دباؤ کی علامت ہو سکتا ہے۔',
          )
        : t(
            'NDVI is $ndviValue. Continue monitoring vegetation condition.',
            'NDVI $ndviValue ہے۔ سبزے/فصل کی حالت کی نگرانی جاری رکھیں۔',
          ),
  ];
}
