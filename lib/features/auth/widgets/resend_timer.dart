import 'package:agriwatch/core/design/app_design.dart';
import 'package:agriwatch/core/design/app_typography.dart';
import 'package:flutter/material.dart';

class ResendTimer extends StatelessWidget {
  final int seconds;
  final bool canResend;
  final bool isLoading;
  final VoidCallback onResend;

  const ResendTimer({
    super.key,
    required this.seconds,
    required this.canResend,
    required this.isLoading,
    required this.onResend,
  });

  @override
  Widget build(BuildContext context) {
    final isUrdu = AppCopy.isUrdu;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          AppCopy.text('Didn’t receive it?', 'کوڈ موصول نہیں ہوا؟'),
          style: AppTypography.bodyCopy.copyWith(
            fontSize: isUrdu ? 12 : 10,
            color: AppDesign.muted,
          ),
        ),
        const SizedBox(width: 5),
        TextButton(
          onPressed: canResend && !isLoading ? onResend : null,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            minimumSize: const Size(48, 48),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            foregroundColor: AppDesign.greenDark,
            disabledForegroundColor: AppDesign.muted,
          ),
          child: Text(
            AppCopy.text('Resend code', 'دوبارہ کوڈ بھیجیں'),
            style:
                (isUrdu ? AppTypography.urduButton : AppTypography.fieldLabel)
                    .copyWith(
                      color: canResend ? AppDesign.greenDark : AppDesign.muted,
                    ),
          ),
        ),
        if (!canResend)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE9ECE6),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              '0:${seconds.toString().padLeft(2, '0')}',
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
                color: AppDesign.ink,
              ),
            ),
          ),
      ],
    );
  }
}
