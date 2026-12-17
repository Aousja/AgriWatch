/// The backend's wheat rust photo check (`image_assessment` in
/// `POST /api/advisory/chat`). It is a model estimate, never a diagnosis.
class ImageAssessment {
  const ImageAssessment({
    required this.rustPercent,
    required this.rustBand,
    required this.severityClass,
    required this.severityMeaning,
    this.classConfidence,
    this.consistent = true,
    this.note,
  });

  /// Share of leaf area marked as rust, 0..100.
  final double? rustPercent;

  /// none | trace | light | moderate | heavy
  final String? rustBand;

  /// 0 | R | MR | MRMS | MS | S
  final String? severityClass;
  final String? severityMeaning;

  /// 0..1
  final double? classConfidence;

  /// False when the two models disagree.
  final bool consistent;

  /// Set when the photo is unclear.
  final String? note;

  /// Reads the assessment, or null when there is none or it is malformed.
  /// Unknown fields are ignored.
  static ImageAssessment? fromJson(Object? json) {
    if (json is! Map) return null;
    double? number(Object? v) =>
        v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);
    String? text(Object? v) {
      final s = v?.toString().trim();
      return s == null || s.isEmpty ? null : s;
    }

    final assessment = ImageAssessment(
      rustPercent: number(json['rust_percent']),
      rustBand: text(json['rust_band']),
      severityClass: text(json['severity_class']),
      severityMeaning: text(json['severity_meaning']),
      classConfidence: number(json['class_confidence']),
      consistent: json['consistent'] is bool
          ? json['consistent'] as bool
          : true,
      note: text(json['note']),
    );
    final hasRust = assessment.rustPercent != null;
    final hasReaction = assessment.severityClass != null;
    return hasRust || hasReaction || assessment.note != null
        ? assessment
        : null;
  }

  /// A fresh chat reply carries `image_assessment` directly; a message
  /// reloaded from the conversation carries it inside `response`.
  static ImageAssessment? fromMessage(Map<String, dynamic> message) {
    final direct = fromJson(message['image_assessment']);
    if (direct != null) return direct;
    final response = message['response'];
    return response is Map ? fromJson(response['image_assessment']) : null;
  }

  /// Show the warning line when the photo was unclear or the models disagree.
  bool get needsWarning => note != null || !consistent;
}
