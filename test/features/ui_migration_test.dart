import 'package:agriwatch/core/design/app_design.dart';
import 'package:agriwatch/core/services/local_storage_service.dart';
import 'package:agriwatch/features/fields/models/farm_field.dart';
import 'package:agriwatch/features/fields/screens/fields_screen.dart';
import 'package:agriwatch/features/profile/screens/app_information_screen.dart';
import 'package:agriwatch/core/design/app_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    await LocalStorageService.init();
  });
  testWidgets(
    'field deletion requires confirmation and reports the correct identity',
    (tester) async {
      String? deleted;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppDesign.theme(),
          home: FieldsScreen(
            initialFields: const [
              FarmField(
                id: 'field-a',
                name: 'North field',
                crop: 'Wheat',
                areaAcres: 2,
              ),
            ],
            initialSelectedFieldId: 'field-a',
            onFieldSelected: (_) {},
            onFieldAdded: (_) {},
            onFieldUpdated: (_) {},
            onFieldDeleted: (id) => deleted = id,
          ),
        ),
      );
      await tester.scrollUntilVisible(find.byTooltip('Field options'), 150);
      await tester.tap(find.byTooltip('Field options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deleted, isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('North field'), findsOneWidget);
      await tester.tap(find.byTooltip('Field options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deleted, 'field-a');
      expect(find.text('North field'), findsNothing);
    },
  );
  for (final language in ['en', 'ur']) {
    for (final width in [320.0, 430.0]) {
      testWidgets('$language information and long button fit $width px', (
        tester,
      ) async {
        await LocalStorageService.setLanguage(language);
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        Widget app(Widget home) => MaterialApp(
          theme: AppDesign.theme(),
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('ur')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: home,
        );
        for (final section in AppInformation.values) {
          await tester.pumpWidget(app(AppInformationScreen(section: section)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(
          app(
            Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(24),
                child: AppButton(
                  label: AppCopy.text(
                    'Review your field and watering information',
                    'اپنے کھیت اور آبپاشی کی معلومات کا جائزہ لیں',
                  ),
                  onPressed: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
