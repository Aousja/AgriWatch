import 'package:flutter/material.dart';

import '../../../chat/image_assessment.dart';
import '../../../core/design/app_design.dart';

/// "Photo check (estimate)" under an assistant reply. Always worded as an
/// estimate from the photo, never as a confirmed diagnosis.
class ImageAssessmentCard extends StatelessWidget {
  const ImageAssessmentCard({
    super.key,
    required this.assessment,
    required this.language,
  });

  final ImageAssessment assessment;

  /// `en`, `ur` or `ur-Latn`.
  final String language;

  /// The card for [message], or nothing when it has no photo check, so
  /// messages without one render exactly as before.
  static Widget forMessage(Map<String, dynamic> message, String language) {
    final assessment = ImageAssessment.fromMessage(message);
    return assessment == null
        ? const SizedBox.shrink()
        : ImageAssessmentCard(assessment: assessment, language: language);
  }

  static const _labels = <String, Map<String, String>>{
    'title': {
      'en': 'Photo check (estimate)',
      'ur': 'تصویر کا جائزہ (اندازہ)',
      'ur-Latn': 'Tasveer ka jaiza (andaza)',
    },
    'rust': {'en': 'Rust', 'ur': 'کنگی', 'ur-Latn': 'Kungi'},
    'of_leaf': {
      'en': 'of leaf',
      'ur': 'پتے کا حصہ',
      'ur-Latn': 'pattay ka hissa',
    },
    'reaction': {'en': 'Reaction', 'ur': 'ردِعمل', 'ur-Latn': 'Radd-e-amal'},
    'disagree': {
      'en': 'The photo checks do not agree. Treat this estimate with care.',
      'ur':
          'تصویر کے جائزے آپس میں متفق نہیں۔ اس اندازے پر احتیاط سے بھروسہ کریں۔',
      'ur-Latn':
          'Tasveer ke jaize aapas mein mutafiq nahi. Is andaze par ehtiyat se bharosa karen.',
    },
    'disclaimer': {
      'en': 'Estimated from your photo, not a confirmed diagnosis.',
      'ur': 'یہ آپ کی تصویر سے اندازہ ہے، تصدیق شدہ تشخیص نہیں۔',
      'ur-Latn':
          'Yeh aap ki tasveer se andaza hai, tasdeeq shuda tashkhees nahi.',
    },
    'none': {'en': 'none', 'ur': 'کوئی نہیں', 'ur-Latn': 'koi nahi'},
    'trace': {'en': 'trace', 'ur': 'معمولی نشان', 'ur-Latn': 'mamooli nishan'},
    'light': {'en': 'light', 'ur': 'ہلکی', 'ur-Latn': 'halki'},
    'moderate': {'en': 'moderate', 'ur': 'درمیانی', 'ur-Latn': 'darmiyani'},
    'heavy': {'en': 'heavy', 'ur': 'شدید', 'ur-Latn': 'shadeed'},
  };

  String _t(String key) =>
      _labels[key]?[language] ?? _labels[key]?['en'] ?? key;

  static String _percent(double value) {
    final rounded = (value * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final a = assessment;
    final urdu = language == 'ur';
    final band = a.rustBand == null ? null : _t(a.rustBand!);
    final rustLine = a.rustPercent == null
        ? null
        : '${_t('rust')}: ${_percent(a.rustPercent!)}% ${_t('of_leaf')}'
              '${band == null ? '' : ' ($band)'}';
    final reactionLine = a.severityClass == null
        ? null
        : '${_t('reaction')}: ${a.severityClass}'
              '${a.severityMeaning == null ? '' : ' – ${a.severityMeaning}'}';
    final warning = a.needsWarning ? (a.note ?? _t('disagree')) : null;
    const muted = TextStyle(color: AppDesign.muted, fontSize: 12, height: 1.4);

    return Directionality(
      textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        key: const ValueKey('image-assessment-card'),
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppDesign.greenSoft.withValues(alpha: .45),
          borderRadius: BorderRadius.circular(AppDesign.radiusSmall),
          border: Border.all(color: AppDesign.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.photo_camera_outlined,
                  size: 16,
                  color: AppDesign.greenDark,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _t('title'),
                    style: const TextStyle(
                      color: AppDesign.greenDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            if (rustLine != null) ...[
              const SizedBox(height: 8),
              Text(rustLine, style: const TextStyle(color: AppDesign.ink)),
            ],
            if (reactionLine != null) ...[
              const SizedBox(height: 4),
              Text(reactionLine, style: const TextStyle(color: AppDesign.ink)),
            ],
            if (warning != null) ...[
              const SizedBox(height: 8),
              Row(
                key: const ValueKey('image-assessment-warning'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: Color(0xFFB26A00),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      warning,
                      style: const TextStyle(
                        color: Color(0xFF8A5200),
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Text(_t('disclaimer'), style: muted),
          ],
        ),
      ),
    );
  }
}
