import 'package:flutter/material.dart';

/// Font families and text styles from the Figma reference stylesheet.
abstract final class AppTypography {
  static const bodyFamily = 'Manrope';
  static const displayFamily = 'Outfit';
  static const urduFamily = 'Noto Nastaliq Urdu';

  static const title = TextStyle(
    fontFamily: displayFamily,
    fontSize: 29,
    fontWeight: FontWeight.w600,
    height: 1.12,
    letterSpacing: -0.7,
  );

  static const heroTitle = TextStyle(
    fontFamily: displayFamily,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    height: 1.09,
    letterSpacing: -0.8,
  );

  static const bodyCopy = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 13,
    height: 1.65,
  );

  static const button = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );

  static const eyebrow = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.6,
  );

  static const fieldLabel = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
  );

  static const fieldInput = TextStyle(fontFamily: bodyFamily, fontSize: 14);

  static const urduButton = TextStyle(
    fontFamily: urduFamily,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.9,
  );

  static const urduField = TextStyle(
    fontFamily: urduFamily,
    fontSize: 14,
    height: 1.8,
  );

  static const urduFieldLabel = TextStyle(
    fontFamily: urduFamily,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 2,
  );

  static const urdu = TextStyle(
    fontFamily: urduFamily,
    fontSize: 13,
    height: 2,
  );

  static const urduHeroTitle = TextStyle(
    fontFamily: urduFamily,
    fontSize: 29,
    fontWeight: FontWeight.w600,
    height: 1.6,
  );

  /// Maps Material text roles to the reference's title, hero, and body styles.
  static TextTheme textTheme() => const TextTheme(
    displayLarge: heroTitle,
    displayMedium: title,
    displaySmall: title,
    headlineLarge: heroTitle,
    headlineMedium: title,
    headlineSmall: title,
    titleLarge: TextStyle(
      fontFamily: displayFamily,
      fontSize: 20,
      fontWeight: FontWeight.w700,
    ),
    titleMedium: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    ),
    titleSmall: fieldLabel,
    bodyLarge: TextStyle(fontFamily: bodyFamily, fontSize: 14, height: 1.5),
    bodyMedium: bodyCopy,
    bodySmall: TextStyle(fontFamily: bodyFamily, fontSize: 10, height: 1.5),
    labelLarge: button,
    labelMedium: fieldLabel,
    labelSmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 9,
      fontWeight: FontWeight.w700,
    ),
  );
}
