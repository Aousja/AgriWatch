double? _d(dynamic v) => v == null ? null : (v as num).toDouble();

class Farm {
  Farm({
    required this.id,
    required this.district,
    required this.latitude,
    required this.longitude,
    required this.crop,
    required this.sowingDate,
    required this.soilTexture,
    required this.waterSource,
    required this.areaAcres,
    required this.language,
    this.name,
    this.canalTurnWeekday,
    this.tubewellDischargeLps,
    this.applicationEfficiency = 0.6,
  });

  final String id;
  final String? name;
  final String district;
  final double latitude;
  final double longitude;
  final String crop;
  final DateTime sowingDate;
  final String soilTexture;
  final String waterSource;
  final int? canalTurnWeekday;
  final double areaAcres;
  final double? tubewellDischargeLps;
  final double applicationEfficiency;
  final String language;

  factory Farm.fromJson(Map<String, dynamic> j) => Farm(
    id: j['id'] as String,
    name: j['name'] as String?,
    district: j['district'] as String,
    latitude: _d(j['latitude'])!,
    longitude: _d(j['longitude'])!,
    crop: j['crop'] as String,
    sowingDate: DateTime.parse(j['sowing_date'] as String),
    soilTexture: j['soil_texture'] as String,
    waterSource: j['water_source'] as String,
    canalTurnWeekday: j['canal_turn_weekday'] as int?,
    areaAcres: _d(j['area_acres'])!,
    tubewellDischargeLps: _d(j['tubewell_discharge_lps']),
    applicationEfficiency: _d(j['application_efficiency']) ?? 0.6,
    language: j['language'] as String? ?? 'ur',
  );
}

class Amounts {
  Amounts(
    this.netMm,
    this.grossMm,
    this.grossInches,
    this.volumeM3,
    this.hours,
  );
  final double netMm;
  final double grossMm;
  final double grossInches;
  final double volumeM3;
  final double? hours;

  static Amounts? fromJson(dynamic j) {
    if (j == null) return null;
    final m = j as Map<String, dynamic>;
    return Amounts(
      _d(m['net_mm'])!,
      _d(m['gross_mm'])!,
      _d(m['gross_inches'])!,
      _d(m['volume_m3_total'])!,
      _d(m['tubewell_hours']),
    );
  }
}

class PlanDay {
  PlanDay({
    required this.date,
    required this.weekday,
    required this.confidence,
    required this.stage,
    required this.action,
    required this.reason,
    required this.et0,
    required this.etc,
    required this.rain,
    required this.depletion,
    required this.raw,
    required this.canalTurnToday,
    this.rainProbability,
    this.daysUntilNeeded,
    this.waterSource,
    this.amounts,
  });

  final DateTime date;
  final String weekday;
  final String confidence;
  final String stage;
  final String action;
  final String reason;
  final double et0;
  final double etc;
  final double rain;
  final double depletion;
  final double raw;
  final bool canalTurnToday;
  final double? rainProbability;
  final int? daysUntilNeeded;
  final String? waterSource;
  final Amounts? amounts;

  factory PlanDay.fromJson(Map<String, dynamic> j) => PlanDay(
    date: DateTime.parse(j['date'] as String),
    weekday: j['weekday'] as String,
    confidence: j['confidence'] as String,
    stage: j['stage'] as String,
    action: j['action'] as String,
    reason: j['reason'] as String,
    et0: _d(j['et0_mm'])!,
    etc: _d(j['etc_mm'])!,
    rain: _d(j['rain_mm'])!,
    depletion: _d(j['depletion_end_mm'])!,
    raw: _d(j['raw_mm'])!,
    canalTurnToday: j['canal_turn_today'] as bool? ?? false,
    rainProbability: _d(j['rain_probability']),
    daysUntilNeeded: j['days_until_irrigation_needed'] as int?,
    waterSource: j['water_source'] as String?,
    amounts: Amounts.fromJson(j['amounts']),
  );
}

class PlanResult {
  PlanResult(
    this.days,
    this.soilBasis,
    this.soilConfidence,
    this.askLastIrrigation,
  );
  final List<PlanDay> days;
  final String soilBasis;
  final String soilConfidence;
  final bool askLastIrrigation;

  factory PlanResult.fromJson(Map<String, dynamic> j) {
    final soil = j['soil'] as Map<String, dynamic>;
    return PlanResult(
      (j['plan'] as List)
          .map((d) => PlanDay.fromJson(d as Map<String, dynamic>))
          .toList(),
      soil['basis'] as String,
      soil['confidence'] as String,
      soil['ask_farmer_last_irrigation_date'] as bool? ?? false,
    );
  }
}

class TraceStep {
  TraceStep(this.step, this.type, this.tool, this.ok, this.summary);
  final int step;
  final String type;
  final String? tool;
  final bool ok;
  final String summary;

  factory TraceStep.fromJson(Map<String, dynamic> j) => TraceStep(
    j['step'] as int,
    j['type'] as String,
    j['tool'] as String?,
    j['ok'] as bool? ?? true,
    (j['summary'] ?? j['text'] ?? '') as String,
  );
}

class AgentResult {
  AgentResult({
    required this.status,
    required this.actionToday,
    required this.message,
    required this.followUps,
    required this.decidedBy,
    required this.model,
    required this.trace,
    required this.plan,
    required this.gateRejections,
    this.amounts,
    this.errorMessage,
  });

  final String status;
  final String actionToday;
  final String message;
  final List<String> followUps;
  final String decidedBy;
  final String model;
  final List<TraceStep> trace;
  final List<PlanDay> plan;
  final int gateRejections;
  final Amounts? amounts;
  final String? errorMessage;

  factory AgentResult.fromJson(Map<String, dynamic> j) => AgentResult(
    status: j['status'] as String,
    actionToday: j['action_today'] as String,
    message: j['message'] as String,
    followUps: (j['follow_up_questions'] as List? ?? []).cast<String>(),
    decidedBy: j['decided_by'] as String,
    model: j['model'] as String,
    trace: (j['trace'] as List)
        .map((t) => TraceStep.fromJson(t as Map<String, dynamic>))
        .toList(),
    plan: (j['plan'] as List)
        .map((d) => PlanDay.fromJson(d as Map<String, dynamic>))
        .toList(),
    gateRejections: j['gate_rejections'] as int? ?? 0,
    amounts: Amounts.fromJson(j['amounts']),
    errorMessage: (j['error'] as Map?)?['message'] as String?,
  );
}
