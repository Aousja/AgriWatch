import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:agriwatch/core/design/app_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../../core/design/app_design.dart';
import '../../../core/config/supabase_config.dart';
import '../services/firebase_auth_service.dart';
import '../services/firebase_phone_verification.dart';
import '../services/supabase_account.dart';
import '../widgets/google_logo_icon.dart';

class LinkedSignInMethodsScreen extends StatefulWidget {
  const LinkedSignInMethodsScreen({super.key});

  @override
  State<LinkedSignInMethodsScreen> createState() =>
      _LinkedSignInMethodsScreenState();
}

class _LinkedSignInMethodsScreenState
    extends State<LinkedSignInMethodsScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _loading = false;
  String? _verificationId;
  String? _verificationOwner;
  bool _confirmingPhone = false;
  late Set<String> _providers;

  String _copy(String english, String urdu) => AppCopy.text(english, urdu);

  @override
  void initState() {
    super.initState();
    _providers = _providerIds;
  }

  Set<String> get _providerIds => SupabaseConfig.useNativeAuth ? {
        for (final identity in SupabaseAccount.user?.identities ?? <supabase.UserIdentity>[])
          if (identity.provider == 'google') 'google.com',
        if (SupabaseAccount.user?.phoneConfirmedAt != null) 'phone',
      } : {
        for (final info in FirebaseAuth.instance.currentUser?.providerData ?? [])
          info.providerId,
      };

  bool _hasProvider(String providerId) => _providers.contains(providerId);

  Future<void> _linkGoogle() async {
    setState(() => _loading = true);
    try {
      if (SupabaseConfig.useNativeAuth) {
        final launched = await SupabaseAccount.auth.linkIdentity(
          supabase.OAuthProvider.google, redirectTo: SupabaseAccount.redirect,
        );
        if (!launched) _showMessage('Unable to link Google. Please try again.', true);
        return;
      }
      final credential = await FirebaseAuthService.instance.getGoogleCredential();
      if (credential == null) return;
      await FirebaseAuthService.instance.linkCredential(credential);
      await _refreshProviders();
      _showMessage('Google has been linked to your AgriWatch account.');
    } on FirebaseAuthException catch (e) {
      _showAuthError(e, 'Google account');
    } catch (_) {
      _showMessage('Unable to link Google. Please try again.', true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _linkEmail() async {
    final details = await _emailDetailsDialog();
    if (details == null) return;

    setState(() => _loading = true);
    try {
      if (SupabaseConfig.useNativeAuth) {
        await SupabaseAccount.auth.updateUser(
          supabase.UserAttributes(email: details.$1, password: details.$2),
          emailRedirectTo: SupabaseAccount.redirect,
        );
        _showMessage('Check your inbox to confirm your email address.');
        return;
      }
      final credential = FirebaseAuthService.instance.emailCredential(
        email: details.$1,
        password: details.$2,
      );
      await FirebaseAuthService.instance.linkCredential(credential);
      await _refreshProviders();
      _showMessage('Email has been linked to your AgriWatch account.');
    } on FirebaseAuthException catch (e) {
      _showAuthError(e, 'Email');
    } catch (_) {
      _showMessage('Unable to update email. Please try again.', true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendPhoneCode() async {
    if (SupabaseConfig.useNativeAuth && !FirebasePhoneVerification.isConfigured) {
      _showMessage('Phone verification is unavailable in this build.', true);
      return;
    }
    final phone = _phoneController.text.trim();
    if (!RegExp(r'^03\d{9}$').hasMatch(phone)) {
      _showMessage('Enter an 11-digit phone number starting with 03.', true);
      return;
    }

    setState(() => _loading = true);
    final owner = SupabaseAccount.currentId;
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: '+92${phone.substring(1)}',
      verificationCompleted: (credential) async {
        if (_confirmingPhone || !mounted) return;
        _confirmingPhone = true;
        try {
          await _confirmPhone(credential, owner);
          await _refreshProviders();
          if (mounted) setState(() => _verificationId = null);
          _showMessage('Phone number has been linked to your account.');
        } on FirebaseAuthException catch (e) {
          _showAuthError(e, 'Phone number');
        } catch (_) {
          _showMessage('Unable to verify this phone number. Please try again.', true);
        } finally {
          _confirmingPhone = false;
          if (mounted) setState(() => _loading = false);
        }
      },
      verificationFailed: (error) {
        if (mounted) setState(() => _loading = false);
        _showMessage(error.message ?? 'Unable to send the verification code.', true);
      },
      codeSent: (verificationId, _) {
        if (mounted) {
          setState(() {
            _verificationId = verificationId;
            _verificationOwner = owner;
            _loading = false;
          });
          _showMessage('Verification code sent.');
        }
      },
      codeAutoRetrievalTimeout: (verificationId) => _verificationId = verificationId,
    );
  }

  Future<void> _verifyPhoneCode() async {
    if (_confirmingPhone) return;
    final verificationId = _verificationId;
    if (verificationId == null || _otpController.text.trim().length != 6) {
      _showMessage('Enter the 6-digit verification code.', true);
      return;
    }

    setState(() => _loading = true);
    _confirmingPhone = true;
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: _otpController.text.trim(),
      );
      await _confirmPhone(credential, _verificationOwner);
      await _refreshProviders();
      _otpController.clear();
      setState(() => _verificationId = null);
      _showMessage('Phone number has been linked to your account.');
    } on FirebaseAuthException catch (e) {
      _showAuthError(e, 'Phone number');
    } catch (_) {
      _showMessage('Unable to verify this phone number. Please try again.', true);
    } finally {
      _confirmingPhone = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refreshProviders() async {
    if (!SupabaseConfig.useNativeAuth) await FirebaseAuth.instance.currentUser?.reload();
    if (mounted) setState(() => _providers = _providerIds);
  }

  Future<void> _confirmPhone(PhoneAuthCredential credential, String? owner) async {
    if (SupabaseConfig.useNativeAuth) {
      if (owner == null) throw StateError('Sign in to verify your phone.');
      await FirebasePhoneVerification.confirm(credential, owner);
    } else {
      await FirebaseAuthService.instance.linkCredential(credential);
    }
  }

  Future<(String, String)?> _emailDetailsDialog() async {
    final email = TextEditingController();
    final password = TextEditingController();
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Link email'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address')),
            const SizedBox(height: 12),
            TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, (email.text.trim(), password.text)), child: const Text('Link')),
        ],
      ),
    );
    email.dispose();
    password.dispose();
    return result;
  }

  void _showAuthError(FirebaseAuthException error, String providerName) {
    final message = error.code == 'credential-already-in-use'
        ? 'This $providerName is already linked to a different AgriWatch account.'
        : error.code == 'provider-already-linked'
            ? '$providerName is already linked to this account.'
            : 'Unable to link $providerName. Please try again.';
    _showMessage(message, true);
  }

  void _showMessage(String message, [bool error = false]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? Colors.red : const Color(0xFF2E7D32),
    ));
  }

  Widget _providerRow({required String id, required String label, required Widget icon, VoidCallback? onLink}) {
    final linked = _hasProvider(id);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      minLeadingWidth: 36,
      leading: SizedBox(width: 36, child: Center(child: icon)),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: AppDesign.ink)),
      subtitle: Text(linked ? _copy('Linked to this account', 'اس اکاؤنٹ سے منسلک') : _copy('Not linked', 'منسلک نہیں')),
      trailing: linked
          ? const Icon(Iconsax.tick_circle, color: Color(0xFF2E7D32))
          : OutlinedButton(onPressed: _loading ? null : onLink, child: Text(_copy('Link', 'منسلک کریں'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_copy('Linked sign-in methods', 'منسلک سائن اِن طریقے'))),
      body: SingleChildScrollView(
        padding: AppDesign.pagePadding.copyWith(top: 20, bottom: 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_copy('Sign-in methods', 'سائن اِن کے طریقے'), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(_copy('Link another method to keep one AgriWatch account and profile.', 'ایک ہی ایگری واچ اکاؤنٹ اور پروفائل رکھنے کے لیے دوسرا طریقہ منسلک کریں۔'), style: const TextStyle(color: AppDesign.muted, height: 1.45)),
            const SizedBox(height: 24),
            Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppDesign.radius), border: Border.all(color: AppDesign.border)), child: Column(children: [
            if (!_hasProvider('phone'))
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                child: TextField(
                  controller: _phoneController,
                  enabled: !_loading && _verificationId == null,
                  textDirection: TextDirection.ltr,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  decoration: InputDecoration(
                    labelText: _copy('Mobile number', 'موبائل نمبر'),
                    hintText: '03XXXXXXXXX',
                  ),
                ),
              ),
            _providerRow(id: 'phone', label: _copy('Phone', 'فون'), icon: const Icon(Iconsax.call, color: AppDesign.greenDark), onLink: _sendPhoneCode),
            if (_verificationId != null) ...[
              const SizedBox(height: 8),
              TextField(controller: _otpController, textDirection: TextDirection.ltr, keyboardType: TextInputType.number, maxLength: 6, decoration: InputDecoration(labelText: _copy('Verification code', 'تصدیقی کوڈ'), counterText: '')),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: _loading ? null : _verifyPhoneCode, child: Text(_copy('Verify and link phone', 'تصدیق کرکے فون منسلک کریں')))),
            ],
            _providerRow(id: 'google.com', label: 'Google', icon: const GoogleLogoIcon(size: 24), onLink: _linkGoogle),
            if (!SupabaseConfig.useNativeAuth || SupabaseAccount.user?.email?.isNotEmpty != true)
              _providerRow(id: 'password', label: _copy('Email and password', 'ای میل اور پاس ورڈ'), icon: const Icon(Iconsax.sms, color: AppDesign.greenDark), onLink: _linkEmail),
            ])),
            if (_loading) const Padding(padding: EdgeInsets.only(top: 20), child: Center(child: CircularProgressIndicator())),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }
}
