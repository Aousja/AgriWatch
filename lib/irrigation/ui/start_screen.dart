import 'package:flutter/material.dart';

import '../api/farm_defaults.dart';
import '../api/irrigation_api.dart';
import '../api/models.dart';
import 'farm_form_screen.dart';
import 'home_screen.dart';
import 'strings.dart';

/// Sign in (unless a token provider is injected), then open the first farm or
/// ask the farmer to set one up.
class StartScreen extends StatefulWidget {
  const StartScreen({
    super.key,
    required this.api,
    required this.language,
    this.profileDistrict,
  });

  final IrrigationApi api;
  final ValueNotifier<String> language;

  /// District from the AgriWatch profile, used when setting up a farm.
  final String? profileDistrict;

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _settingUp = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.api.signedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openFarm());
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.signIn(_email.text, _password.text);
      await _openFarm();
    } on ApiFailure catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openFarm() async {
    setState(() => _busy = true);
    try {
      final farms = await widget.api.farms();
      if (!mounted) return;
      Farm? farm = farms.isEmpty ? null : farms.first;
      var autoCreated = false;
      if (farm == null) {
        // Set the farm up without asking; the farmer can edit it later.
        setState(() => _settingUp = true);
        final profile = await automaticFarmProfile(
          language: widget.language.value,
          profileDistrict: widget.profileDistrict,
        );
        if (!mounted) return;
        setState(() => _settingUp = false);
        if (profile != null) {
          farm = await widget.api.saveFarm(profile);
          autoCreated = true;
          if (!mounted) return;
        }
      }
      // No location at all (GPS off and no profile district): ask once.
      farm ??= await Navigator.of(context).push<Farm>(
        MaterialPageRoute(
          builder: (_) => FarmFormScreen(
            api: widget.api,
            language: widget.language,
            profileDistrict: widget.profileDistrict,
          ),
        ),
      );
      if (farm == null || !mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HomeScreen(
            api: widget.api,
            farm: farm!,
            language: widget.language,
            autoCreated: autoCreated,
          ),
        ),
      );
    } on ApiFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _settingUp = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: widget.language,
      builder: (context, lang, _) {
        final s = S(lang);
        return Directionality(
          textDirection: s.direction,
          child: Scaffold(
            appBar: AppBar(title: Text(s.t('app_title'))),
            body: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.water_drop_outlined,
                      size: 64,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 24),
                    if (!widget.api.signedIn) ...[
                      TextField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(labelText: s.t('email')),
                      ),
                      TextField(
                        controller: _password,
                        obscureText: true,
                        decoration: InputDecoration(labelText: s.t('password')),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _signIn,
                        child: Text(s.t('sign_in')),
                      ),
                    ],
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    if (_settingUp) Text(s.t('setting_up')),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                      if (widget.api.signedIn)
                        TextButton(
                          onPressed: _openFarm,
                          child: Text(s.t('retry')),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
