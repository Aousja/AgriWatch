import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/design/app_design.dart';
import '../../core/design/app_typography.dart';

/// Shown only while a real workspace request is outstanding.
class WorkspaceLoadingScreen extends StatelessWidget {
  const WorkspaceLoadingScreen({super.key, this.role, this.district});
  final String? role;
  final String? district;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'AgriWatch',
              textDirection: TextDirection.ltr,
              style: AppTypography.title.copyWith(color: AppDesign.greenDark),
            ),
            const SizedBox(height: 24),
            ExcludeSemantics(
              child: SvgPicture.string(_landscape, width: 220, height: 220),
            ),
            Text(
              AppCopy.text(
                'A LITTLE CARE. A CLEARER PICTURE.',
                'تھوڑی سی توجہ۔ واضح صورتحال۔',
              ),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 14),
            Text(
              role == 'farmer'
                  ? AppCopy.text(
                      'Getting your field ready.',
                      'آپ کی زرعی دنیا تیار ہو رہی ہے۔',
                    )
                  : AppCopy.text(
                      'Getting your AgriWatch ready.',
                      'آپ کا ایگری واچ تیار ہو رہا ہے۔',
                    ),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Text(
              AppCopy.text(
                'Your local world, thoughtfully connected. Just a moment.',
                'آپ کی مقامی دنیا، ایک جگہ۔ بس ایک لمحہ۔',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (MediaQuery.disableAnimationsOf(context))
              const Icon(Icons.hourglass_empty, color: AppDesign.green)
            else
              const CircularProgressIndicator(color: AppDesign.green),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                AppCopy.text('Opening your workspace', 'آپ کا صفحہ کھل رہا ہے'),
              ),
            ),
            if (district?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 24),
              Text(district!, textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    ),
  );
}

const _landscape =
    '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 240" fill="none">
<circle cx="120" cy="120" r="105" stroke="#E5E8DF"/><circle cx="120" cy="120" r="94" stroke="#E5E8DF"/>
<circle cx="120" cy="120" r="88" fill="#EDF2E3"/><circle cx="163" cy="77" r="18" fill="#F8F1DD"/>
<path d="M40 140c27-27 49-31 77-15s47 11 83-12" stroke="#6F7868"/>
<path d="m40 149 76-41 87 43-77 45-86-47Z" fill="#E5EDDB" stroke="#36734C"/>
<path d="m55 141 86 46M71 133l86 45M87 124l86 45M103 116l86 44m-133 42 76-42m-60 51 76-43m-60 52 76-44" stroke="#B3C797"/>
<path d="M41 178c24-12 37-8 51 5s31 14 52 2 34-16 53-9" stroke="#5D8C97" stroke-width="5"/>
<path d="M119 143V87m0 30c-17 0-25-9-25-23 16 0 25 9 25 23Zm0-12c16 0 24-9 24-22-15 0-24 8-24 22Z" fill="#EDF2E3" stroke="#173E2C" stroke-width="3"/>
</svg>''';
