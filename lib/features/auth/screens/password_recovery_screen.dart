import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/design/app_design.dart';
import '../../../core/design/app_components.dart';
import '../../../core/config/supabase_config.dart';
import '../services/supabase_account.dart';
import '../auth_gate.dart';

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({
    super.key,
    this.initialEmail = '',
    this.sendReset,
  });
  final String initialEmail;
  final Future<void> Function(String email)? sendReset;
  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class CompletePasswordRecoveryScreen extends StatefulWidget {
  const CompletePasswordRecoveryScreen({super.key, required this.accountId});

  final String accountId;

  @override
  State<CompletePasswordRecoveryScreen> createState() =>
      _CompletePasswordRecoveryScreenState();
}

class _CompletePasswordRecoveryScreenState
    extends State<CompletePasswordRecoveryScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (SupabaseAccount.currentId != widget.accountId) {
      setState(
        () => _error = 'This recovery session has expired. Request a new link.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SupabaseAccount.auth.updateUser(
        UserAttributes(password: _password.text),
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AuthGate()),
        (_) => false,
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Unable to save your password. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reset password')),
    body: Form(
      key: _form,
      child: ListView(
        padding: AppDesign.pagePadding.copyWith(top: 24),
        children: [
          TextFormField(
            controller: _password,
            obscureText: true,
            enabled: !_busy,
            autofillHints: const [AutofillHints.newPassword],
            decoration: const InputDecoration(labelText: 'New password'),
            validator: (value) => (value?.length ?? 0) < 6
                ? 'Enter at least 6 characters.'
                : null,
            onFieldSubmitted: (_) => _save(),
          ),
          if (_error != null) Text(_error!),
          const SizedBox(height: 20),
          AppButton(label: 'Save password', onPressed: _busy ? null : _save),
        ],
      ),
    ),
  );
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _busy = false;
  bool _accepted = false;
  String? _error;
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final sender =
          widget.sendReset ??
          (String email) => SupabaseConfig.useNativeAuth
              ? SupabaseAccount.auth.resetPasswordForEmail(
                  email,
                  redirectTo: SupabaseAccount.redirect,
                )
              : FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      await sender(_email.text.trim()).timeout(const Duration(seconds: 30));
      if (mounted) setState(() => _accepted = true);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      // Do not expose whether an address has a registered account.
      if (error.code == 'user-not-found') {
        setState(() => _accepted = true);
      } else {
        setState(
          () => _error = error.code == 'too-many-requests'
              ? AppCopy.text(
                  'Too many requests. Please try again later.',
                  'درخواستیں زیادہ ہیں۔ کچھ دیر بعد کوشش کریں۔',
                )
              : AppCopy.text(
                  'The request could not be completed. Check your connection and retry.',
                  'درخواست مکمل نہیں ہوئی۔ انٹرنیٹ چیک کریں اور دوبارہ کوشش کریں۔',
                ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = AppCopy.text(
            'The request could not be confirmed. Check your inbox before retrying.',
            'درخواست کی تصدیق نہیں ہو سکی۔ دوبارہ کوشش سے پہلے اپنا ان باکس دیکھیں۔',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(AppCopy.text('Account recovery', 'اکاؤنٹ کی بحالی')),
    ),
    body: Form(
      key: _form,
      child: ListView(
        padding: AppDesign.pagePadding.copyWith(top: 24, bottom: 28),
        children: [
          const Icon(Icons.lock_reset, color: AppDesign.green, size: 48),
          const SizedBox(height: 24),
          Text(
            AppCopy.text('Forgot your password?', 'پاس ورڈ بھول گئے؟'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          Text(
            AppCopy.text(
              'Use the email for your email/password account. Phone and Google accounts use their original sign-in method.',
              'ای میل اور پاس ورڈ والے اکاؤنٹ کی ای میل استعمال کریں۔ فون اور گوگل اکاؤنٹس کے لیے اصل سائن اِن طریقہ استعمال کریں۔',
            ),
          ),
          const SizedBox(height: 24),
          if (_accepted)
            Semantics(
              liveRegion: true,
              child: AppCard(
                child: Text(
                  AppCopy.text(
                    'If this address has an eligible account, check its inbox for reset instructions. Delivery may take a few minutes.',
                    'اگر اس ای میل کا موزوں اکاؤنٹ موجود ہے تو بحالی کی ہدایات کے لیے ان باکس دیکھیں۔ ای میل آنے میں چند منٹ لگ سکتے ہیں۔',
                  ),
                ),
              ),
            )
          else ...[
            TextFormField(
              controller: _email,
              enabled: !_busy,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(
                labelText: AppCopy.text('Email address', 'ای میل ایڈریس'),
              ),
              validator: (value) =>
                  RegExp(
                    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                  ).hasMatch(value?.trim() ?? '')
                  ? null
                  : AppCopy.text(
                      'Enter a valid email address.',
                      'درست ای میل ایڈریس درج کریں۔',
                    ),
            ),
            const SizedBox(height: 20),
            if (_error != null) ...[
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 12),
            ],
            AppButton(
              label: AppCopy.text(
                'Send reset instructions',
                'بحالی کی ہدایات بھیجیں',
              ),
              onPressed: _busy ? null : _send,
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ],
      ),
    ),
  );
}
