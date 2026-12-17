import 'package:agriwatch/chat/image_assessment.dart';
import 'package:agriwatch/features/advisory/widgets/image_assessment_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> assessmentJson({bool consistent = true, String? note}) => {
  'rust_percent': 3.2,
  'rust_band': 'light',
  'severity_class': 'MS',
  'severity_meaning': 'moderately susceptible reaction',
  'class_confidence': 0.8,
  'consistent': consistent,
  'note': note,
  'model_version': 'future-field-is-ignored',
};

Future<void> render(
  WidgetTester tester,
  Map<String, dynamic> message, {
  String language = 'en',
}) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: Column(
        children: [
          const Text('Answer text'),
          ImageAssessmentCard.forMessage(message, language),
        ],
      ),
    ),
  ),
);

void main() {
  testWidgets('card is shown with rust and reaction lines', (tester) async {
    await render(tester, {
      'role': 'assistant',
      'content': 'Answer text',
      'image_assessment': assessmentJson(),
    });
    expect(find.byKey(const ValueKey('image-assessment-card')), findsOneWidget);
    expect(find.text('Photo check (estimate)'), findsOneWidget);
    expect(find.text('Rust: 3.2% of leaf (light)'), findsOneWidget);
    expect(
      find.text('Reaction: MS – moderately susceptible reaction'),
      findsOneWidget,
    );
    expect(
      find.text('Estimated from your photo, not a confirmed diagnosis.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('image-assessment-warning')),
      findsNothing,
    );
  });

  testWidgets('no card when image_assessment is null or missing', (
    tester,
  ) async {
    for (final message in [
      {'role': 'assistant', 'content': 'Answer text', 'image_assessment': null},
      {'role': 'assistant', 'content': 'Answer text'},
      {
        'role': 'assistant',
        'content': 'Answer text',
        'response': {'answer': 'Answer text', 'image_assessment': null},
      },
    ]) {
      await render(tester, message);
      expect(find.byKey(const ValueKey('image-assessment-card')), findsNothing);
      expect(find.text('Answer text'), findsOneWidget);
    }
  });

  testWidgets('note is shown as a warning line', (tester) async {
    await render(tester, {
      'role': 'assistant',
      'image_assessment': assessmentJson(
        note: 'Photo is blurry; leaf unclear.',
      ),
    });
    expect(
      find.byKey(const ValueKey('image-assessment-warning')),
      findsOneWidget,
    );
    expect(find.text('Photo is blurry; leaf unclear.'), findsOneWidget);
  });

  testWidgets('inconsistent models show a warning even without a note', (
    tester,
  ) async {
    await render(tester, {
      'role': 'assistant',
      'image_assessment': assessmentJson(consistent: false),
    });
    expect(
      find.byKey(const ValueKey('image-assessment-warning')),
      findsOneWidget,
    );
  });

  testWidgets('Urdu labels are used in Urdu', (tester) async {
    await render(tester, {
      'role': 'assistant',
      'image_assessment': assessmentJson(),
    }, language: 'ur');
    expect(find.text('تصویر کا جائزہ (اندازہ)'), findsOneWidget);
    expect(find.textContaining('3.2%'), findsOneWidget);
  });

  test('a reloaded message carries the assessment inside response', () {
    final assessment = ImageAssessment.fromMessage({
      'role': 'assistant',
      'content': 'Answer text',
      'response': {
        'answer': 'Answer text',
        'image_assessment': assessmentJson(),
      },
    });
    expect(assessment?.rustPercent, 3.2);
    expect(assessment?.severityClass, 'MS');
    expect(assessment?.classConfidence, 0.8);
  });

  test('malformed values are ignored, not crashed on', () {
    expect(ImageAssessment.fromJson('not a map'), isNull);
    expect(ImageAssessment.fromJson(<String, dynamic>{}), isNull);
    expect(
      ImageAssessment.fromJson({
        'rust_percent': 'x',
        'severity_class': 'R',
      })?.rustPercent,
      isNull,
    );
  });
}
