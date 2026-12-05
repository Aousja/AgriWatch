import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/design/app_design.dart';
import '../complaints/models/complaint.dart';
import '../complaints/screens/submit_complaint_screen.dart';
import '../profile/models/user_profile.dart';
import 'authority_workspace.dart' show newAuthorityRequestId;

class RoutedReportScreen extends StatefulWidget {
  const RoutedReportScreen({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<RoutedReportScreen> createState() => _RoutedReportScreenState();
}

class _RoutedReportScreenState extends State<RoutedReportScreen> {
  static const categories = {
    'crop_damage': 'Crop damage',
    'irrigation': 'Irrigation or canal shortage',
    'drinking_water': 'Drinking water shortage',
    'disaster': 'Drought or disaster impact',
    'humanitarian': 'Humanitarian assistance',
    'technical': 'Incorrect alert or technical issue',
    'review': 'Other drought-related situation',
  };
  final _form = GlobalKey<FormState>();
  final _description = TextEditingController();
  late Future<List<Map<String, dynamic>>> _locationFuture = _locations();
  String? _category, _location, _requestId, _attemptPayload;
  bool _busy = false;
  String? _error;

  Future<List<Map<String, dynamic>>> _locations() async {
    final rows =
        await Supabase.instance.client.rpc('aw_jurisdictions_v1') as List;
    return rows.cast<Map<String, dynamic>>();
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous || user.uid != widget.profile.uid) {
      setState(() => _error = 'Sign in again to submit your report.');
      return;
    }
    final description = _description.text.trim();
    final payload = [_category, _location, description].join('\u0000');
    if (_attemptPayload != payload) {
      _requestId = newAuthorityRequestId();
      _attemptPayload = payload;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final row = await Supabase.instance.client.rpc(
        'aw_submit_report_v1',
        params: {
          'request_id': _requestId,
          'category_key': _category,
          'location_id': _location,
          'description': description,
          'reporter_name': widget.profile.name,
          'reporter_role': widget.profile.role == 'farmer'
              ? 'farmer'
              : 'public',
        },
      );
      if (!mounted) return;
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
        Navigator.pop(context);
        return;
      }
      final report = Complaint.fromSupabase(row as Map<String, dynamic>);
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ComplaintSuccessScreen(
            complaint: report,
            profile: widget.profile,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not confirm submission. Retry with the same details to recover the receipt.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Report drought impact')),
      body: FutureBuilder(
        future: _locationFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final locations = snapshot.data;
          if (locations == null || locations.isEmpty) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() => _locationFuture = _locations()),
                child: const Text('Incident locations unavailable. Retry'),
              ),
            );
          }
          return Form(
            key: _form,
            child: ListView(
              padding: AppDesign.pagePadding.copyWith(top: 16, bottom: 24),
              children: [
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Category'),
                  initialValue: _category,
                  isExpanded: true,
                  items: categories.entries
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.key,
                          child: Text(item.value),
                        ),
                      )
                      .toList(),
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _category = value),
                  validator: (value) =>
                      value == null ? 'Select a category.' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Incident district / province',
                  ),
                  initialValue: _location,
                  isExpanded: true,
                  items: locations
                      .map(
                        (item) => DropdownMenuItem(
                          value: item['id'] as String,
                          child: Text(
                            '${item['district']}, ${item['province']}',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _location = value),
                  validator: (value) =>
                      value == null ? 'Select the incident location.' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  enabled: !_busy,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 4000,
                  decoration: const InputDecoration(
                    labelText: 'What happened?',
                  ),
                  validator: (value) => (value?.trim().length ?? 0) < 10
                      ? 'Enter at least 10 characters.'
                      : null,
                ),
                if (_error != null) Text(_error!),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? 'Submitting…' : 'Submit report'),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
