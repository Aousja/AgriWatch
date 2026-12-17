import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' hide OAuthProvider;
import 'package:flutter/material.dart';
import 'package:agriwatch/core/design/app_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_typography.dart';
import '../../../core/services/local_storage_service.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/config/supabase_config.dart';
import '../auth_gate.dart';
import '../services/firebase_auth_service.dart';
import '../services/supabase_account.dart';
import '../services/supabase_phone_auth.dart';
import '../widgets/auth_textfield.dart';
import '../widgets/google_logo_icon.dart';
import 'email_auth_screen.dart';
import 'otp_screen.dart';

class PhoneScreen extends StatefulWidget {
  final String mode;

  const PhoneScreen({super.key, this.mode = 'signIn'});

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final TextEditingController phoneController = TextEditingController();
  bool isLoading = false;
  StreamSubscription<AuthState>? _oauthSubscription;
  bool _openingAccount = false;

  bool get _isUrdu => LocalStorageService.getLanguage() == 'ur';
  bool get isValid => PhoneUtils.isValid(phoneController.text);
  bool get _isSignIn => widget.mode == 'signIn';

  @override
  void initState() {
    super.initState();
    phoneController.addListener(_onPhoneChanged);
    if (SupabaseConfig.useNativeAuth && SupabaseConfig.isConfigured) {
      _oauthSubscription = SupabaseAccount.auth.onAuthStateChange.listen((change) {
        if (change.event == AuthChangeEvent.signedIn &&
            change.session != null && mounted && ModalRoute.of(context)?.isCurrent == true) {
          _openSupabaseAccount();
        }
      }, onError: (Object _) {
        if (mounted) setState(() => isLoading = false);
      });
    }
  }

  void _onPhoneChanged() => setState(() {});

  @override
  void dispose() {
    _oauthSubscription?.cancel();
    phoneController
      ..removeListener(_onPhoneChanged)
      ..dispose();
    super.dispose();
  }

  Future<void> sendOTP() async {
    if (!isValid || isLoading) return;

    setState(() => isLoading = true);

    if (SupabaseConfig.useNativeAuth) {
      await _sendSupabaseOtp();
      return;
    }

    await FirebaseAuthService.instance.sendOTP(
      phoneNumber: PhoneUtils.firebaseNumber(phoneController.text),
      codeSent: (verificationId) {
        if (!mounted) return;
        setState(() => isLoading = false);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OTPScreen(
              phoneNumber: PhoneUtils.firebaseNumber(phoneController.text),
              verificationId: verificationId,
              mode: widget.mode,
            ),
          ),
        );
      },
      onVerificationCompleted: (_) async {
        if (!mounted) return;
        setState(() => isLoading = false);
        await LocalStorageService.setLoggedIn(true);
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const AuthGate()),
          (route) => false,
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

  Future<void> _sendSupabaseOtp() async {
    final phone = PhoneUtils.firebaseNumber(phoneController.text);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await SupabasePhoneAuth.send(phone, createUser: !_isSignIn);
      if (!mounted) return;
      setState(() => isLoading = false);
      navigator.push(
        MaterialPageRoute(
          builder: (_) => OTPScreen(
            phoneNumber: phone,
            verificationId: '',
            mode: widget.mode,
          ),
        ),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => isLoading = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(SupabasePhoneAuth.message(error)),
          backgroundColor: AppColors.clay,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => isLoading = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(_copy(
            'Could not send the code. Check your connection and try again.',
            'کوڈ نہیں بھیجا جا سکا۔ انٹرنیٹ چیک کریں اور دوبارہ کوشش کریں۔',
          )),
          backgroundColor: AppColors.clay,
        ),
      );
    }
  }

  Future<void> _signInWithGoogle() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);
    try {
      if (SupabaseConfig.useNativeAuth) {
        final launched = await SupabaseAccount.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: SupabaseAccount.redirect,
        );
        if (!launched && mounted) {
          messenger?.showSnackBar(const SnackBar(content: Text('Unable to open Google sign-in.')));
        }
        return;
      }
      final credential = await FirebaseAuthService.instance.signInWithGoogle();
      if (!mounted) return;
      if (credential == null) {
        messenger?.showSnackBar(
          const SnackBar(content: Text('Google sign-in was cancelled.')),
        );
        return;
      }

      final isNewUser = credential.additionalUserInfo?.isNewUser ?? false;
      if (_isSignIn && isNewUser) {
        await FirebaseAuth.instance.currentUser?.delete();
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        messenger?.showSnackBar(
          const SnackBar(
            content: Text('No Google account found. Please sign up first.'),
            backgroundColor: AppColors.clay,
          ),
        );
        return;
      }
      if (!_isSignIn && !isNewUser) {
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        messenger?.showSnackBar(
          const SnackBar(
            content: Text(
              'This account already exists. Please sign in instead.',
            ),
            backgroundColor: AppColors.clay,
          ),
        );
        return;
      }

      await LocalStorageService.setLoggedIn(true);
      if (!mounted) return;
      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthGate()),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().toLowerCase();
      if (message.contains('cancel') || message.contains('aborted')) return;
      if (error is FirebaseAuthException &&
          error.code == 'account-exists-with-different-credential') {
        messenger?.showSnackBar(
          const SnackBar(
            content: Text(
              'An account already exists for this email. Please sign in with the method you originally used, then link this one from Settings.',
            ),
            backgroundColor: AppColors.clay,
          ),
        );
        return;
      }
      messenger?.showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: AppColors.clay,
        ),
      );
    }
  }

  Future<void> _openSupabaseAccount() async {
    if (_openingAccount) return;
    _openingAccount = true;
    await LocalStorageService.setLoggedIn(true);
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context, MaterialPageRoute(builder: (_) => const AuthGate()), (_) => false,
    );
  }

  Future<void> _toggleLanguage() async {
    await LocalStorageService.setLanguage(_isUrdu ? 'en' : 'ur');
    if (mounted) setState(() {});
  }

  void _switchMode() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PhoneScreen(mode: _isSignIn ? 'signUp' : 'signIn'),
      ),
    );
  }

  TextStyle get _urduStyle => const TextStyle(
    fontFamily: AppTypography.urduFamily,
    height: 2,
  );

  String _copy(String english, String urdu) => _isUrdu ? urdu : english;

  @override
  Widget build(BuildContext context) {
    final direction = _isUrdu ? TextDirection.rtl : TextDirection.ltr;
    final title = _copy(
      _isSignIn ? 'Access your AgriWatch account' : 'Create your AgriWatch account',
      _isSignIn
          ? '\u0627\u067e\u0646\u06d2 \u0627\u06af\u0631\u06cc \u0648\u0627\u0686 \u0627\u06a9\u0627\u0624\u0646\u0679 \u0645\u06cc\u06ba \u062f\u0627\u062e\u0644 \u06c1\u0648\u06ba'
          : '\u0627\u067e\u0646\u0627 \u0627\u06af\u0631\u06cc \u0648\u0627\u0686 \u0627\u06a9\u0627\u0624\u0646\u0679 \u0628\u0646\u0627\u0626\u06cc\u06ba',
    );
    final copy = SupabaseConfig.useNativeAuth ? _copy(
      'Use the same mobile number, Google or email account you use on the AgriWatch website.',
      'وہی موبائل نمبر، گوگل یا ای میل اکاؤنٹ استعمال کریں جو آپ ایگری واچ ویب سائٹ پر استعمال کرتے ہیں۔',
    ) : _copy(
      _isSignIn
          ? "Use your Pakistani mobile number and we'll send a secure sign-in code."
          : "Start with your Pakistani mobile number. No password needed—we'll send a one-time SMS code.",
      _isSignIn
          ? '\u0627\u067e\u0646\u0627 \u067e\u0627\u06a9\u0633\u062a\u0627\u0646\u06cc \u0645\u0648\u0628\u0627\u0626\u0644 \u0646\u0645\u0628\u0631 \u062f\u0631\u062c \u06a9\u0631\u06cc\u06ba\u060c \u06c1\u0645 \u0622\u067e \u06a9\u0648 \u0633\u0627\u0626\u0646 \u0627\u0646 \u06a9\u0648\u0688 \u0628\u06be\u06cc\u062c\u06cc\u06ba \u06af\u06d2\u06d4'
          : '\u067e\u0627\u06a9\u0633\u062a\u0627\u0646\u06cc \u0645\u0648\u0628\u0627\u0626\u0644 \u0646\u0645\u0628\u0631 \u0633\u06d2 \u0634\u0631\u0648\u0639 \u06a9\u0631\u06cc\u06ba\u06d4 \u067e\u0627\u0633\u0648\u0631\u0688 \u06a9\u06cc \u0636\u0631\u0648\u0631\u062a \u0646\u06c1\u06cc\u06ba\u2014\u06c1\u0645 \u0627\u06cc\u06a9 \u0628\u0627\u0631 \u0627\u0633\u062a\u0639\u0645\u0627\u0644 \u06c1\u0648\u0646\u06d2 \u0648\u0627\u0644\u0627 \u0627\u06cc\u0633 \u0627\u06cc\u0645 \u0627\u06cc\u0633 \u06a9\u0648\u0688 \u0628\u06be\u06cc\u062c\u06cc\u06ba \u06af\u06d2\u06d4',
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppColors.paper,
      body: SafeArea(
        child: Directionality(
          textDirection: direction,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                MediaQuery.viewInsetsOf(context).bottom + 28,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 52),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _topBar(),
                    const SizedBox(height: 18),
                    Text(
                      _copy(_isSignIn ? 'WELCOME BACK' : 'JOIN AGRIWATCH',
                          _isSignIn ? '\u062e\u0648\u0634 \u0622\u0645\u062f\u06cc\u062f' : '\u0627\u06af\u0631\u06cc \u0648\u0627\u0686 \u0645\u06cc\u06ba \u0634\u0627\u0645\u0644 \u06c1\u0648\u06ba'),
                      textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                      style: (_isUrdu ? _urduStyle : AppTypography.eyebrow)
                          .copyWith(color: AppColors.green, letterSpacing: _isUrdu ? 0 : 1.6),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                      style: (_isUrdu ? _urduStyle.copyWith(fontSize: 23, fontWeight: FontWeight.w700) : AppTypography.title.copyWith(fontSize: 27)),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      copy,
                      textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                      style: (_isUrdu ? _urduStyle.copyWith(fontSize: 12, color: AppColors.inkSoft) : AppTypography.bodyCopy.copyWith(color: AppColors.inkSoft)),
                    ),
                    const SizedBox(height: 18),
                    ...[
                      _authCard(),
                      const SizedBox(height: 17),
                      _divider(),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Expanded(child: _socialButton(google: true)),
                        const SizedBox(width: 10),
                        Expanded(child: _socialButton(google: false)),
                      ],
                    ),
                    if (_isSignIn)
                      Align(
                        alignment: Alignment.center,
                        child: TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => EmailAuthScreen(mode: widget.mode)),
                          ),
                          child: Text(_copy('Forgot password?', '\u067e\u0627\u0633\u0648\u0631\u0688 \u0628\u06be\u0648\u0644 \u06af\u0626\u06d2\u061f'), style: const TextStyle(color: AppColors.green, decoration: TextDecoration.underline)),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        Text(_copy(_isSignIn ? 'New to AgriWatch?' : 'Already have an account?', _isSignIn ? '\u0627\u06af\u0631\u06cc \u0648\u0627\u0686 \u067e\u0631 \u0646\u0626\u06d2 \u06c1\u06cc\u06ba\u061f' : '\u067e\u06c1\u0644\u06d2 \u0633\u06d2 \u0627\u06a9\u0627\u0624\u0646\u0679 \u0645\u0648\u062c\u0648\u062f \u06c1\u06d2\u061f'), style: (_isUrdu ? _urduStyle : const TextStyle()).copyWith(fontSize: 12, color: AppColors.inkSoft)),
                        TextButton(onPressed: _switchMode, child: Text(_copy(_isSignIn ? 'Create account' : 'Sign in', _isSignIn ? '\u0627\u06a9\u0627\u0624\u0646\u0679 \u0628\u0646\u0627\u0626\u06cc\u06ba' : '\u0633\u0627\u0626\u0646 \u0627\u0646 \u06a9\u0631\u06cc\u06ba'), style: (_isUrdu ? _urduStyle : const TextStyle()).copyWith(color: AppColors.green, fontWeight: FontWeight.w700, decoration: TextDecoration.underline))),
                      ],
                    ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() => Row(
    children: [
      IconButton(
        onPressed: () => Navigator.pop(context),
        style: IconButton.styleFrom(
          fixedSize: const Size(40, 40),
          backgroundColor: AppColors.surface.withValues(alpha: .65),
          side: const BorderSide(color: AppColors.line),
        ),
        icon: const Icon(Iconsax.arrow_left, size: 20),
      ),
      const Spacer(),
      OutlinedButton.icon(
        onPressed: _toggleLanguage,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.line),
          backgroundColor: AppColors.surface.withValues(alpha: .65),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          visualDensity: VisualDensity.compact,
        ),
        icon: const Icon(Icons.language, size: 16),
        label: Text(_isUrdu ? 'English' : '\u0627\u0631\u062f\u0648', style: TextStyle(fontFamily: _isUrdu ? AppTypography.bodyFamily : AppTypography.urduFamily, fontSize: 12, fontWeight: FontWeight.w700)),
      ),
    ],
  );

  Widget _authCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface.withValues(alpha: .8),
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [BoxShadow(color: Color(0x0D0B3D1E), blurRadius: 32, offset: Offset(0, 10))],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_copy('Mobile number', '\u0645\u0648\u0628\u0627\u0626\u0644 \u0646\u0645\u0628\u0631'), style: (_isUrdu ? _urduStyle : const TextStyle()).copyWith(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
        const SizedBox(height: 7),
        AuthTextField(controller: phoneController),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Iconsax.security_safe, size: 16, color: AppColors.greenDark),
            const SizedBox(width: 6),
            Expanded(child: Text(_copy('Only Pakistani mobile numbers are supported.', '\u0635\u0631\u0641 \u067e\u0627\u06a9\u0633\u062a\u0627\u0646\u06cc \u0645\u0648\u0628\u0627\u0626\u0644 \u0646\u0645\u0628\u0631\u0632 \u0627\u0633\u062a\u0639\u0645\u0627\u0644 \u06a9\u06cc\u0627 \u062c\u0627 \u0633\u06a9\u062a\u06d2 \u06c1\u06cc\u06ba\u06d4'), style: (_isUrdu ? _urduStyle : const TextStyle()).copyWith(fontSize: 10, color: AppColors.inkSoft))),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 54,
          child: ElevatedButton(
            onPressed: isValid && !isLoading ? sendOTP : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: AppColors.surface,
              disabledBackgroundColor: AppColors.green.withValues(alpha: .65),
              elevation: 2,
              shadowColor: AppColors.green.withValues(alpha: .2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
            child: Row(
              children: [
                const Spacer(),
                if (isLoading) ...[
                  const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.surface)),
                  const SizedBox(width: 8),
                ],
                Text(_copy(isLoading ? 'Sending…' : 'Continue with phone number', isLoading ? '\u0628\u06be\u06cc\u062c\u0627 \u062c\u0627 \u0631\u06c1\u0627 \u06c1\u06d2\u2026' : '\u0641\u0648\u0646 \u0646\u0645\u0628\u0631 \u0633\u06d2 \u062c\u0627\u0631\u06cc \u0631\u06a9\u06be\u06cc\u06ba'), style: (_isUrdu ? _urduStyle : const TextStyle()).copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.surface)),
                const Spacer(),
                const Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _divider() => Row(
    children: [
      const Expanded(child: Divider(color: AppColors.line)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Text(_copy('OR CONTINUE WITH', '\u06cc\u0627 \u0627\u0633 \u0637\u0631\u06cc\u0642\u06d2 \u0633\u06d2 \u062c\u0627\u0631\u06cc \u0631\u06a9\u06be\u06cc\u06ba'), style: (_isUrdu ? _urduStyle : const TextStyle()).copyWith(color: AppColors.inkSoft, fontSize: 9, letterSpacing: _isUrdu ? 0 : .8)),
      ),
      const Expanded(child: Divider(color: AppColors.line)),
    ],
  );

  Widget _socialButton({required bool google}) => SizedBox(
    height: 54,
    child: OutlinedButton.icon(
      onPressed: google
          ? _signInWithGoogle
          : () => Navigator.push(context, MaterialPageRoute(builder: (_) => EmailAuthScreen(mode: widget.mode))),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        backgroundColor: AppColors.surface.withValues(alpha: .75),
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      icon: google ? const GoogleLogoIcon(size: 20) : const Icon(Iconsax.sms, size: 21),
      label: Text(_copy(google ? 'Google' : 'Email', google ? '\u06af\u0648\u06af\u0644' : '\u0627\u06cc \u0645\u06cc\u0644'), style: (_isUrdu ? _urduStyle : const TextStyle()).copyWith(fontSize: 13, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
  );
}
