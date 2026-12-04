import 'package:flutter/material.dart';
import 'package:agriwatch/core/design/app_icons.dart';

import '../../core/design/app_design.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key, this.standalone = false});
  final bool standalone;

  @override
  Widget build(BuildContext context) => standalone
      ? Scaffold(
          appBar: AppBar(title: Text(AppCopy.text('Notifications', 'اطلاعات'))),
          body: const AlertsScreen(),
        )
      : SafeArea(
          child: ListView(
            padding: AppDesign.pagePadding.copyWith(top: 24, bottom: 32),
            children: [
              Text(
                AppCopy.text(
                  'YOUR DISTRICT. YOUR NEXT STEP.',
                  'آپ کا ضلع۔ آپ کا اگلا قدم۔',
                ),
                style: const TextStyle(
                  color: AppDesign.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                AppCopy.text('Alerts', 'انتباہات'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppDesign.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppCopy.text(
                  'Drought, weather and local notices for your area.',
                  'آپ کے علاقے کے لیے خشک سالی، موسم اور مقامی اطلاعات۔',
                ),
                style: const TextStyle(color: AppDesign.muted, height: 1.5),
              ),
              const SizedBox(height: 22),
              _UnavailableNotice(),
            ],
          ),
        );
}

class _UnavailableNotice extends StatelessWidget {
  const _UnavailableNotice();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppDesign.border),
      borderRadius: BorderRadius.circular(AppDesign.radius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppDesign.greenSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Iconsax.notification_bing,
            color: AppDesign.greenDark,
            size: 24,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          AppCopy.text(
            'Live alerts unavailable',
            'براہ راست انتباہات دستیاب نہیں',
          ),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppDesign.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AppCopy.text(
            'The live alert service is not connected to this mobile app. This does not mean there are no local risks.',
            'براہ راست انتباہات کی سروس اس موبائل ایپ سے منسلک نہیں۔ اس کا مطلب یہ نہیں کہ مقامی خطرات موجود نہیں ہیں۔',
          ),
          style: const TextStyle(color: AppDesign.muted, height: 1.55),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppDesign.canvas,
            borderRadius: BorderRadius.circular(AppDesign.radiusSmall),
          ),
          child: Row(
            children: [
              const Icon(Iconsax.info_circle, color: AppDesign.muted, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppCopy.text(
                    'No live alerts are being shown.',
                    'کوئی براہ راست انتباہ نہیں دکھایا جا رہا۔',
                  ),
                  style: const TextStyle(
                    color: AppDesign.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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
