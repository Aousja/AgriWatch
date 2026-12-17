import 'package:flutter/material.dart';

import '../../../core/design/app_design.dart';
import '../../../core/services/local_storage_service.dart';

/// Text size from 1 (smallest) to 5 (largest) for the whole app. Changes
/// apply immediately, so the preview and this screen resize as you choose.
class TextSizeScreen extends StatelessWidget {
  const TextSizeScreen({super.key});

  static String label(int level) => switch (level) {
    1 => AppCopy.text('Smallest', 'سب سے چھوٹا'),
    2 => AppCopy.text('Small', 'چھوٹا'),
    3 => AppCopy.text('Normal', 'عام'),
    4 => AppCopy.text('Large', 'بڑا'),
    _ => AppCopy.text('Largest', 'سب سے بڑا'),
  };

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: LocalStorageService.textSize,
      builder: (context, level, _) => Scaffold(
        appBar: AppBar(title: Text(AppCopy.text('Text size', 'تحریر کا سائز'))),
        body: ListView(
          padding: AppDesign.pagePadding.copyWith(top: 16, bottom: 28),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppCopy.text('Size', 'سائز'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '$level · ${label(level)}',
                          style: const TextStyle(
                            color: AppDesign.greenDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text('A', style: TextStyle(fontSize: 13)),
                        Expanded(
                          child: Slider(
                            value: level.toDouble(),
                            min: 1,
                            max: LocalStorageService.textScales.length
                                .toDouble(),
                            divisions:
                                LocalStorageService.textScales.length - 1,
                            label: '$level',
                            semanticFormatterCallback: (v) =>
                                '${v.round()} · ${label(v.round())}',
                            onChanged: (v) =>
                                LocalStorageService.setTextSize(v.round()),
                          ),
                        ),
                        const Text(
                          'A',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (
                          var i = 1;
                          i <= LocalStorageService.textScales.length;
                          i++
                        )
                          Text(
                            '$i',
                            style: TextStyle(
                              color: i == level
                                  ? AppDesign.greenDark
                                  : AppDesign.muted,
                              fontWeight: i == level
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              AppCopy.text('Preview', 'نمونہ'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppCopy.text('Drought outlook', 'خشک سالی کا جائزہ'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppCopy.text(
                        'This is how text will look across AgriWatch.',
                        'ایگری واچ میں تحریر اس طرح نظر آئے گی۔',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (level != LocalStorageService.normalTextSize) ...[
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => LocalStorageService.setTextSize(
                    LocalStorageService.normalTextSize,
                  ),
                  child: Text(
                    AppCopy.text('Reset to normal', 'عام سائز پر واپس'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
