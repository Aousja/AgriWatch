import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_typography.dart';
import '../../../core/services/local_storage_service.dart';
import '../widgets/welcome_atlas.dart';
import 'phone_screen.dart';
import '../../explore/explore_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  bool get _isUrdu => LocalStorageService.getLanguage() == 'ur';

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fade = CurvedAnimation(parent: _entrance, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.012),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entrance, curve: Curves.easeOut));
    _entrance.forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Future<void> _toggleLanguage() async {
    await LocalStorageService.setLanguage(_isUrdu ? 'en' : 'ur');
    if (mounted) setState(() {});
  }

  void _openAuth({required bool returning}) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PhoneScreen(mode: returning ? 'signIn' : 'signUp'),
      ),
    );
  }

  void _showPublicExploreNotice() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text(_isUrdu ? 'عوامی نقشہ' : 'Public Explore'),
          ),
          body: const ExploreScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUrdu = _isUrdu;
    final textDirection = isUrdu ? TextDirection.rtl : TextDirection.ltr;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
              child: Directionality(
                textDirection: textDirection,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _WelcomeTopBar(
                      isUrdu: isUrdu,
                      onLanguageTap: _toggleLanguage,
                    ),
                    const SizedBox(height: 6),
                    const _AtlasBleed(),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isUrdu
                                ? 'پاکستان کے لیے مقامی معلومات'
                                : 'LOCAL INSIGHT FOR PAKISTAN',
                            textAlign: isUrdu
                                ? TextAlign.right
                                : TextAlign.left,
                            style:
                                (isUrdu
                                        ? AppTypography.urduFieldLabel
                                        : AppTypography.eyebrow)
                                    .copyWith(
                                      color: AppColors.green,
                                      letterSpacing: isUrdu ? 0 : 1.6,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                          ),
                          const SizedBox(height: 9),
                          Text(
                            isUrdu
                                ? 'اپنی زمین کو سمجھیں۔ اہم چیزوں کی حفاظت کریں۔'
                                : 'Understand your land.\nProtect what matters.',
                            textAlign: isUrdu
                                ? TextAlign.right
                                : TextAlign.left,
                            style:
                                (isUrdu
                                        ? AppTypography.urduHeroTitle
                                        : AppTypography.heroTitle)
                                    .copyWith(color: AppColors.ink),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            isUrdu
                                ? 'خشک سالی کی صورتحال، مقامی انتباہات اور بروقت زرعی رہنمائی—سادہ اور قابل اعتماد۔'
                                : 'Drought conditions, local alerts and timely farm guidance—made clear and dependable.',
                            textAlign: isUrdu
                                ? TextAlign.right
                                : TextAlign.left,
                            style:
                                (isUrdu
                                        ? AppTypography.urdu
                                        : AppTypography.bodyCopy)
                                    .copyWith(color: AppColors.inkSoft),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    _ActionLabel(
                      isUrdu: isUrdu,
                      text: isUrdu
                          ? 'AgriWatch پر نئے ہیں؟'
                          : 'New to AgriWatch?',
                    ),
                    const SizedBox(height: 8),
                    _WelcomeButton(
                      isUrdu: isUrdu,
                      label: isUrdu ? 'اکاؤنٹ بنائیں' : 'Create an account',
                      onPressed: () => _openAuth(returning: false),
                    ),
                    const SizedBox(height: 3),
                    _ActionLabel(
                      isUrdu: isUrdu,
                      text: isUrdu
                          ? 'پہلے سے اکاؤنٹ موجود ہے؟'
                          : 'Already have an account?',
                    ),
                    const SizedBox(height: 8),
                    _WelcomeButton(
                      isUrdu: isUrdu,
                      secondary: true,
                      label: isUrdu ? 'سائن اِن کریں' : 'Sign in',
                      onPressed: () => _openAuth(returning: true),
                    ),
                    const SizedBox(height: 1),
                    _PublicExploreLink(
                      isUrdu: isUrdu,
                      onPressed: _showPublicExploreNotice,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeTopBar extends StatelessWidget {
  const _WelcomeTopBar({required this.isUrdu, required this.onLanguageTap});

  final bool isUrdu;
  final VoidCallback onLanguageTap;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: isUrdu ? 60 : 48,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Image.asset(
                    'assets/images/Agriwatch logo.png',
                    width: 32,
                    height: 32,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'AgriWatch',
                      textDirection: TextDirection.ltr,
                      style: AppTypography.title.copyWith(
                        fontSize: 20,
                        color: AppColors.greenDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.72),
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LanguageOption(
                    label: 'EN',
                    selected: !isUrdu,
                    onTap: isUrdu ? onLanguageTap : null,
                  ),
                  _LanguageOption(
                    label: '\u{0627}\u{0631}\u{062F}\u{0648}',
                    selected: isUrdu,
                    isUrdu: true,
                    onTap: isUrdu ? null : onLanguageTap,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.isUrdu = false,
  });
  final String label;
  final bool selected;
  final bool isUrdu;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.green : Colors.transparent,
    borderRadius: BorderRadius.circular(99),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Text(
          label,
          style: (isUrdu ? AppTypography.urduButton : AppTypography.button)
              .copyWith(
                color: selected ? Colors.white : AppColors.inkSoft,
                fontSize: 12,
              ),
        ),
      ),
    ),
  );
}

class _WelcomeIcon extends StatelessWidget {
  const _WelcomeIcon({
    required this.drawing,
    required this.color,
    this.size = 20,
  });

  final String drawing;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final stroke = color
        .toARGB32()
        .toRadixString(16)
        .padLeft(8, '0')
        .substring(2);
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#$stroke" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">$drawing</svg>',
      width: size,
      height: size,
    );
  }
}

class _AtlasBleed extends StatelessWidget {
  const _AtlasBleed();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      margin: const EdgeInsets.only(bottom: 3),
      child: const WelcomeAtlas(),
    );
  }
}

class _ActionLabel extends StatelessWidget {
  const _ActionLabel({required this.isUrdu, required this.text});

  final bool isUrdu;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: isUrdu ? TextAlign.right : TextAlign.left,
      style: (isUrdu ? AppTypography.urduFieldLabel : AppTypography.fieldLabel)
          .copyWith(color: AppColors.inkSoft, fontSize: 10),
    );
  }
}

class _WelcomeButton extends StatelessWidget {
  const _WelcomeButton({
    required this.isUrdu,
    required this.label,
    required this.onPressed,
    this.secondary = false,
  });

  final bool isUrdu;
  final String label;
  final VoidCallback onPressed;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final foreground = secondary ? AppColors.ink : Colors.white;
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: Material(
        color: secondary
            ? Colors.white.withValues(alpha: 0.75)
            : AppColors.green,
        elevation: secondary ? 0 : 5,
        shadowColor: const Color(0x33226B52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: secondary
              ? const BorderSide(color: AppColors.line)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style:
                      (isUrdu ? AppTypography.urduButton : AppTypography.button)
                          .copyWith(color: foreground),
                ),
              ),
              if (!secondary)
                PositionedDirectional(
                  end: 18,
                  child: _WelcomeIcon(
                    drawing: isUrdu
                        ? '<path d="M19 12H5M10 7l-5 5 5 5"/>'
                        : '<path d="M5 12h14M14 7l5 5-5 5"/>',
                    size: 20,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PublicExploreLink extends StatelessWidget {
  const _PublicExploreLink({required this.isUrdu, required this.onPressed});

  final bool isUrdu;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.ink,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          alignment: isUrdu ? Alignment.centerRight : Alignment.centerLeft,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Row(
          children: [
            const _WelcomeIcon(
              drawing:
                  '<path d="m4 6 5-2 6 2 5-2v14l-5 2-6-2-5 2V6Z"/><path d="M9 4v14M15 6v14"/>',
              color: AppColors.ink,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                isUrdu
                    ? 'بغیر اکاؤنٹ خشک سالی کی معلومات دیکھیں'
                    : 'Explore public drought information',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    (isUrdu
                            ? AppTypography.urduFieldLabel
                            : AppTypography.fieldLabel)
                        .copyWith(fontSize: 11, color: AppColors.ink),
              ),
            ),
            const SizedBox(width: 8),
            _WelcomeIcon(
              drawing: isUrdu
                  ? '<path d="m15 18-6-6 6-6"/>'
                  : '<path d="m9 18 6-6-6-6"/>',
              color: AppColors.ink,
            ),
          ],
        ),
      ),
    );
  }
}
