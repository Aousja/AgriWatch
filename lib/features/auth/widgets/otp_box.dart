import 'package:flutter/material.dart';
import '../../../core/design/app_design.dart';
import '../../../core/design/app_colors.dart';

class OTPBox extends StatelessWidget {
  final String value;
  final bool active;
  final bool filled;
  final bool hasError;

  const OTPBox({
    super.key,
    required this.value,
    required this.active,
    required this.filled,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: filled ? 1 : 0.92,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),

        height: 53,

        decoration: BoxDecoration(
          color: filled ? AppDesign.greenSoft : Colors.white,

          borderRadius: BorderRadius.circular(11),

          border: Border.all(
            color: hasError
                ? AppColors.clay
                : active
                    ? AppDesign.green
                    : AppDesign.border,
            width: active ? 1.5 : 1,
          ),

          boxShadow: [
            if (active && !hasError)
              BoxShadow(
                color: AppDesign.green.withValues(alpha: .10),
                blurRadius: 0,
                spreadRadius: 3,
              ),
          ],
        ),

        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),

            transitionBuilder: (child, animation) {
              return ScaleTransition(
                scale: animation,
                child: FadeTransition(
                  opacity: animation,
                  child: child,
                ),
              );
            },

            child: Text(
              value,
              key: ValueKey(value),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
