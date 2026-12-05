import 'package:flutter/material.dart';
import 'package:agriwatch/core/design/app_icons.dart';

import '../../core/services/local_storage_service.dart';
import '../../core/design/app_design.dart';
import '../../core/design/app_typography.dart';
import '../auth/screens/welcome_screen.dart';

class LanguageScreen extends StatefulWidget {
  final bool returnToPrevious;
  const LanguageScreen({super.key, this.returnToPrevious = false});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  String? selectedLanguage;

  @override
  void initState() {
    super.initState();
    if (widget.returnToPrevious) {
      selectedLanguage = LocalStorageService.getLanguage();
    }
  }

  Future<void> _continue() async {
    if (selectedLanguage == null) return;

    await LocalStorageService.setLanguage(selectedLanguage!);

    if (!mounted) return;

    if (widget.returnToPrevious) {
      Navigator.pop(context, selectedLanguage);
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    const green = AppDesign.green;

    return Scaffold(
      appBar: widget.returnToPrevious ? AppBar() : null,
      backgroundColor: AppDesign.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            children: [
              Image.asset(
                "assets/images/Agriwatch logo.png",
                width: 230,
                height: 230,
              ),

              const SizedBox(height: 12),

              const Text(
                "Choose Your Language",
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontFamily: AppTypography.bodyFamily,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                  color: AppDesign.ink,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'اپنی زبان منتخب کریں',
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontFamily: AppTypography.urduFamily,
                  fontWeight: FontWeight.w600,
                  height: 1.8,
                  color: AppDesign.ink,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                "Continue in your preferred language.",
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: AppTypography.bodyFamily,
                  color: Colors.grey.shade700,
                  height: 1.5,
                ),
              ),
              Text(
                'اپنی پسندیدہ زبان میں جاری رکھیں۔',
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: AppTypography.urduFamily,
                  color: Colors.grey.shade700,
                  height: 1.8,
                ),
              ),

              const SizedBox(height: 22),

              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  AppCopy.text('Select one', 'ایک زبان منتخب کریں'),
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              _languageCard(
                title: "English",
                subtitle: "Continue in English",
                languageCode: "en",
                icon: Iconsax.language_square,
              ),

              const SizedBox(height: 12),

              _languageCard(
                title: "اردو",
                subtitle: "اردو میں جاری رکھیں",
                languageCode: "ur",
                icon: Iconsax.translate,
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,

                child: ElevatedButton(
                  onPressed: selectedLanguage == null ? null : _continue,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'Continue  |  '),
                        TextSpan(
                          text: 'جاری رکھیں',
                          style: TextStyle(
                            fontFamily: AppTypography.urduFamily,
                          ),
                        ),
                      ],
                    ),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: AppTypography.bodyFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.8,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _languageCard({
    required String title,
    required String subtitle,
    required String languageCode,
    required IconData icon,
  }) {
    final selected = selectedLanguage == languageCode;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        setState(() {
          selectedLanguage = languageCode;
        });
      },
      child: Semantics(
        button: true,
        selected: selected,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE8F5E9) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? const Color(0xFF2E7D32) : Colors.grey.shade300,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFFE8F5E9),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: selected ? Colors.white : const Color(0xFF2E7D32),
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      textDirection: languageCode == 'ur'
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 15,
                        fontFamily: languageCode == 'ur'
                            ? AppTypography.urduFamily
                            : AppTypography.bodyFamily,
                        height: languageCode == 'ur' ? 1.8 : 1.4,
                        fontWeight: selected
                            ? FontWeight.bold
                            : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      textDirection: languageCode == 'ur'
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 13,
                        fontFamily: languageCode == 'ur'
                            ? AppTypography.urduFamily
                            : AppTypography.bodyFamily,
                        height: languageCode == 'ur' ? 1.8 : 1.4,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: selected
                    ? const Icon(
                        Iconsax.tick_circle,
                        key: ValueKey("selected"),
                        color: Color(0xFF2E7D32),
                        size: 24,
                      )
                    : const SizedBox(key: ValueKey("unselected"), width: 30),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
