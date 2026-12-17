import 'dart:async';

import 'package:agriwatch/core/design/app_design.dart';
import 'package:agriwatch/core/design/app_colors.dart';
import 'package:agriwatch/core/design/app_typography.dart';
import 'package:agriwatch/features/auth/widgets/otp_input.dart';
import 'package:agriwatch/features/auth/widgets/resend_timer.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import 'package:flutter/material.dart';
import 'package:agriwatch/core/design/app_icons.dart';
import 'package:lottie/lottie.dart';

import '../auth_gate.dart';
import '../../../core/config/supabase_config.dart';
import '../services/firebase_auth_service.dart';
import '../services/supabase_phone_auth.dart';

class OTPScreen extends StatefulWidget {
  final String phoneNumber;
  final String verificationId;
  final String mode;

  const OTPScreen({
    super.key,
    required this.phoneNumber,
    required this.verificationId,
    this.mode = 'signIn',
  });

  @override
  State<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends State<OTPScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late String _verificationId;
  String otp = '';
  bool isLoading = false;
  bool showSuccess = false;
  bool showError = false;
  bool invalidCode = false;
  bool codeExpired = false;
  bool canResend = false;
  int seconds = 60;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _verificationId = widget.verificationId;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
    _startTimer();
  }

  void _startTimer() {
    timer?.cancel();
    setState(() {
      seconds = 60;
      canResend = false;
    });
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (seconds <= 1) {
        t.cancel();
        if (mounted) {
          setState(() {
            seconds = 0;
            canResend = true;
          });
        }
      } else if (mounted) {
        setState(() => seconds--);
      }
    });
  }

  Future<void> verifyOTP() async {
    if (!RegExp(r'^\d{6}$').hasMatch(otp) || isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      isLoading = true;
      codeExpired = false;
    });
    try {
      if (SupabaseConfig.useNativeAuth) {
        await SupabasePhoneAuth.verify(widget.phoneNumber, otp);
      } else {
        await FirebaseAuthService.instance.verifyOTP(
          verificationId: _verificationId,
          smsCode: otp,
        );
      }
      if (!mounted) return;
      setState(() {
        isLoading = false;
        showSuccess = true;
      });

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AuthGate()),
        (route) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      final expired = SupabasePhoneAuth.isExpired(e);
      setState(() {
        isLoading = false;
        showError = true;
        codeExpired = expired;
        invalidCode = !expired;
        if (expired) canResend = true;
      });
      if (!mounted) return;
      setState(() => showError = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(SupabasePhoneAuth.message(e)),
          backgroundColor: AppColors.clay,
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final expired = e.code == 'session-expired' || e.code == 'code-expired';
      final message = e.code == 'invalid-verification-code'
          ? AppCopy.text(
              'That code doesn’t look right. Please check and try again.',
              'یہ کوڈ درست نہیں لگتا۔ براہ کرم دوبارہ چیک کریں۔',
            )
          : expired
          ? AppCopy.text(
              'This code has expired. Request a fresh code below.',
              'یہ کوڈ ختم ہو چکا ہے۔ نیا کوڈ منگوائیں۔',
            )
          : (e.message ??
                AppCopy.text(
                  'Verification failed. Please try again.',
                  'تصدیق ناکام ہوئی۔ دوبارہ کوشش کریں۔',
                ));
      setState(() {
        isLoading = false;
        showError = true;
        codeExpired = expired;
        invalidCode = e.code == 'invalid-verification-code';
        if (expired) canResend = true;
      });

      if (!mounted) return;
      setState(() => showError = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.clay),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        showError = true;
        invalidCode = false;
      });

      if (!mounted) return;
      setState(() => showError = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppCopy.text(
              'Verification failed. Check your connection and try again.',
              'تصدیق ناکام ہوئی۔ انٹرنیٹ چیک کریں اور دوبارہ کوشش کریں۔',
            ),
          ),
          backgroundColor: AppColors.clay,
        ),
      );
    }
  }

  Future<void> resendOTP() async {
    if (isLoading || !canResend) return;
    setState(() => isLoading = true);
    if (SupabaseConfig.useNativeAuth) {
      try {
        await SupabasePhoneAuth.send(
          widget.phoneNumber,
          createUser: widget.mode != 'signIn',
        );
        if (!mounted) return;
        setState(() {
          isLoading = false;
          otp = '';
          invalidCode = false;
          codeExpired = false;
        });
        _startTimer();
      } on AuthException catch (e) {
        if (!mounted) return;
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(SupabasePhoneAuth.message(e)),
            backgroundColor: AppColors.clay,
          ),
        );
      }
      return;
    }
    await FirebaseAuthService.instance.sendOTP(
      phoneNumber: widget.phoneNumber,
      codeSent: (id) {
        if (!mounted) return;
        setState(() {
          _verificationId = id;
          isLoading = false;
          otp = '';
          invalidCode = false;
          codeExpired = false;
        });
        _startTimer();
      },
      onVerificationCompleted: (_) async {
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const AuthGate()),
          (_) => false,
        );
      },
      onError: (error) {
        if (!mounted) return;
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: AppColors.clay),
        );
      },
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isUrdu = AppCopy.isUrdu;
    return Scaffold(
      backgroundColor: AppDesign.canvas,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: AppDesign.canvas,
        leading: IconButton(
          tooltip: AppCopy.text('Go back', 'واپس'),
          icon: const Icon(Iconsax.arrow_left, size: 21),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          AppCopy.text('SECURE VERIFICATION', 'محفوظ تصدیق'),
          style: AppTypography.eyebrow.copyWith(
            color: AppDesign.muted,
            letterSpacing: isUrdu ? 0 : 1.1,
            fontFamily: isUrdu
                ? AppTypography.urduFamily
                : AppTypography.bodyFamily,
          ),
        ),
        centerTitle: false,
      ),
      body: Stack(
        children: [
          SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 32,
                  ),
                  child: FadeTransition(
                    opacity: _fade,
                    child: Directionality(
                      textDirection: isUrdu
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _phoneBadge(),
                          const SizedBox(height: 22),
                          Text(
                            AppCopy.text(
                              'Enter the 6-digit code',
                              'چھ ہندسوں کا کوڈ درج کریں',
                            ),
                            style:
                                (isUrdu
                                        ? AppTypography.urduHeroTitle
                                        : AppTypography.title)
                                    .copyWith(color: AppDesign.ink),
                          ),
                          const SizedBox(height: 8),
                          Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: AppCopy.text(
                                    'We sent an SMS to ',
                                    'ہم نے ایس ایم ایس بھیجا ہے ',
                                  ),
                                ),
                                TextSpan(
                                  text: widget.phoneNumber,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppDesign.ink,
                                  ),
                                ),
                              ],
                            ),
                            textDirection: TextDirection.ltr,
                            textAlign: isUrdu
                                ? TextAlign.right
                                : TextAlign.left,
                            style:
                                (isUrdu
                                        ? AppTypography.urdu
                                        : AppTypography.bodyCopy)
                                    .copyWith(color: AppDesign.muted),
                          ),
                          const SizedBox(height: 9),
                          TextButton.icon(
                            onPressed: () => Navigator.pop(context),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              alignment: isUrdu
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              minimumSize: const Size(0, 32),
                            ),
                            icon: const Icon(Iconsax.edit_2, size: 15),
                            label: Text(
                              AppCopy.text('Edit number', 'نمبر تبدیل کریں'),
                              style: AppTypography.fieldLabel.copyWith(
                                color: AppDesign.greenDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          OTPInput(
                            key: ValueKey(_verificationId),
                            hasError: invalidCode || codeExpired,
                            onChanged: (value) => setState(() {
                              otp = value;
                              codeExpired = false;
                              invalidCode = false;
                            }),
                          ),
                          if (codeExpired) ...[
                            const SizedBox(height: 10),
                            _inlineNotice(
                              AppCopy.text(
                                'This code has expired. Request a fresh code below.',
                                'یہ کوڈ ختم ہو چکا ہے۔ نیچے نیا کوڈ منگوائیں۔',
                              ),
                              warning: true,
                            ),
                          ] else if (invalidCode) ...[
                            const SizedBox(height: 10),
                            _inlineNotice(
                              AppCopy.text(
                                'That code doesn’t look right. Please check and try again.',
                                'یہ کوڈ درست نہیں لگتا۔ براہ کرم دوبارہ چیک کریں۔',
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          ResendTimer(
                            seconds: seconds,
                            canResend: canResend,
                            isLoading: isLoading,
                            onResend: resendOTP,
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: otp.length == 6 && !isLoading
                                  ? verifyOTP
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppDesign.greenDark,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: AppDesign.greenDark
                                    .withValues(alpha: .36),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                elevation: 0,
                              ),
                              child: isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          AppCopy.text(
                                            'Verify and continue',
                                            'تصدیق کریں اور آگے بڑھیں',
                                          ),
                                          style: (isUrdu
                                              ? AppTypography.urduButton
                                              : AppTypography.button),
                                        ),
                                        const SizedBox(width: 9),
                                        Icon(
                                          isUrdu
                                              ? Iconsax.arrow_left_2
                                              : Iconsax.arrow_right_3,
                                          size: 17,
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: Text(
                              AppCopy.text(
                                'SMS autofill works automatically on supported phones.',
                                'معاون فونز پر ایس ایم ایس کوڈ خودکار طور پر درج ہو جاتا ہے۔',
                              ),
                              textAlign: TextAlign.center,
                              style:
                                  (isUrdu
                                          ? AppTypography.urdu
                                          : AppTypography.bodyCopy)
                                      .copyWith(
                                        color: AppDesign.muted,
                                        fontSize: isUrdu ? 12 : 10,
                                      ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (isLoading || showSuccess || showError)
            Positioned.fill(child: _feedbackOverlay()),
        ],
      ),
    );
  }

  Widget _phoneBadge() => Container(
    width: 58,
    height: 58,
    decoration: BoxDecoration(
      color: AppDesign.greenSoft,
      borderRadius: BorderRadius.circular(19),
    ),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        const Center(
          child: Icon(Iconsax.call, size: 24, color: AppDesign.green),
        ),
        Positioned(
          right: -4,
          bottom: -4,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: AppDesign.greenDark,
              shape: BoxShape.circle,
              border: Border.all(color: AppDesign.canvas, width: 3),
            ),
            child: const Icon(
              Iconsax.tick_circle,
              size: 13,
              color: Colors.white,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _inlineNotice(String text, {bool warning = false}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
    decoration: BoxDecoration(
      color: warning ? const Color(0xFFFFF5D8) : AppDesign.clayPale,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Icon(
          Iconsax.info_circle,
          size: 17,
          color: warning ? const Color(0xFF795C17) : AppColors.clay,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: AppCopy.isUrdu ? 12 : 10,
              height: 1.5,
              color: warning ? const Color(0xFF795C17) : AppColors.clay,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _feedbackOverlay() {
    if (showSuccess) {
      return ColoredBox(
        color: AppDesign.canvas,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/images/Agriwatch logo.png', width: 82),
              const SizedBox(height: 16),
              SizedBox(
                width: 160,
                height: 160,
                child: Lottie.asset(
                  'assets/animations/check.json',
                  repeat: false,
                ),
              ),
              Text(
                AppCopy.text('Phone verified', 'فون کی تصدیق ہو گئی'),
                style: AppTypography.title.copyWith(color: AppDesign.ink),
              ),
              const SizedBox(height: 8),
              Text(
                AppCopy.text('Welcome to AgriWatch', 'ایگری واچ میں خوش آمدید'),
                style: AppTypography.bodyCopy.copyWith(color: AppDesign.muted),
              ),
            ],
          ),
        ),
      );
    }
    if (showError) {
      return ColoredBox(
        color: AppDesign.canvas.withValues(alpha: .96),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 150,
                height: 150,
                child: Lottie.asset(
                  'assets/animations/Tomato Error.json',
                  repeat: false,
                ),
              ),
              Text(
                AppCopy.text('Check your code', 'اپنا کوڈ چیک کریں'),
                style: AppTypography.title.copyWith(color: AppColors.clay),
              ),
            ],
          ),
        ),
      );
    }
    return ColoredBox(
      color: AppDesign.canvas.withValues(alpha: .82),
      child: Center(
        child: SizedBox(
          width: 90,
          height: 90,
          child: Lottie.asset('assets/animations/Loading in green.json'),
        ),
      ),
    );
  }
}
