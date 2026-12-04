import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/local_storage_service.dart';
import 'app_colors.dart';
import 'app_typography.dart';

class AppCopy {
  static bool get isUrdu => LocalStorageService.getLanguage() == 'ur';

  static String text(String english, String urdu) => isUrdu ? urdu : english;
}

class AppDesign {
  static const green = AppColors.green;
  static const greenDark = AppColors.greenDark;
  static const greenSoft = AppColors.greenPale;
  static const canvas = AppColors.paper;
  static const ink = AppColors.ink;
  static const muted = AppColors.inkSoft;
  static const border = AppColors.line;
  static const clayPale = AppColors.clayPale;
  static const radiusSmall = 12.0;
  static const radiusMedium = 18.0;
  static const radiusLarge = 28.0;
  static const radius = radiusMedium;
  static const phoneStatusBarHeight = 44.0;
  static const shadow = BoxShadow(
    color: Color.fromRGBO(22, 53, 45, 0.18),
    offset: Offset(0, 24),
    blurRadius: 70,
  );
  static const pagePadding = EdgeInsets.symmetric(horizontal: 20);

  static ThemeData theme() => _theme();

  static ThemeData _theme() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.green,
      onPrimary: AppColors.surface,
      secondary: AppColors.lime,
      onSecondary: AppColors.ink,
      tertiary: AppColors.blue,
      onTertiary: AppColors.surface,
      error: AppColors.clay,
      onError: AppColors.surface,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      outline: AppColors.line,
      surfaceContainerHighest: AppColors.paper,
      secondaryContainer: AppColors.greenPale,
      onSecondaryContainer: AppColors.greenDark,
      errorContainer: AppColors.clayPale,
      onErrorContainer: AppColors.clay,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.paper,
      fontFamily: AppTypography.bodyFamily,
      fontFamilyFallback: const [AppTypography.urduFamily],
      textTheme: AppCopy.isUrdu
          ? AppTypography.textTheme()
                .apply(fontFamily: AppTypography.urduFamily)
                .copyWith(
                  bodyMedium: AppTypography.urdu,
                  headlineMedium: AppTypography.urduHeroTitle,
                )
          : AppTypography.textTheme(),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        constraints: const BoxConstraints(minHeight: 54),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        fillColor: AppColors.surface.withValues(alpha: 0.72),
        hintStyle: const TextStyle(color: Color(0xFF9AA8A3)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
          borderSide: const BorderSide(color: green, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: greenSoft,
        labelTextStyle: WidgetStatePropertyAll(
          const TextStyle(
            fontFamily: AppTypography.bodyFamily,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class AppSectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const AppSectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppDesign.ink,
            ),
          ),
        ),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: AppDesign.greenSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppDesign.green, size: 30),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppDesign.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppDesign.muted, height: 1.45),
          ),
          if (action != null) ...[const SizedBox(height: 22), action!],
        ],
      ),
    );
  }
}

class StatusCard extends StatelessWidget {
  const StatusCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDesign.radius),
        border: Border.all(color: AppDesign.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppDesign.greenSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.eco_outlined, color: AppDesign.green),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppCopy.text('Monitoring data', 'نگرانی کا ڈیٹا'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppDesign.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppCopy.text(
                    'Live local conditions will appear here once monitoring is connected.',
                    'لائیو مقامی حالات کی نگرانی منسلک ہونے کے بعد یہاں ظاہر ہوں گے۔',
                  ),
                  style: const TextStyle(color: AppDesign.muted, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const ActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppDesign.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppDesign.green, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppDesign.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppDesign.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppDesign.muted),
            ],
          ),
        ),
      ),
    );
  }
}
