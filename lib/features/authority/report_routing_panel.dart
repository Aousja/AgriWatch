import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'authority_workspace.dart' show newAuthorityRequestId;

/// Opt-in extended contract. Legacy report retrieval is never replaced by this
/// panel; a missing RPC cannot hide an existing CMP record.
class ReportRoutingPanel extends StatefulWidget {
  const ReportRoutingPanel({
    super.key,
    required this.caseId,
    required this.district,
  });
  final String caseId, district;
  @override
  State<ReportRoutingPanel> createState() => _ReportRoutingPanelState();
}

class _ReportRoutingPanelState extends State<ReportRoutingPanel> {
  Map<String, dynamic>? _tracking;
  List<Map<String, dynamic>> _locations = [];
  bool _busy = true;
  String? _error, _category, _location, _replyKey, _replyBody;
  final _reply = TextEditingController();
  static const categories = {
    'crop_damage': 'Crop damage',
    'irrigation': 'Irrigation / canal shortage',
    'drinking_water': 'Drinking water shortage',
    'disaster': 'Drought / disaster impact',
    'humanitarian': 'Humanitarian assistance',
    'technical': 'Prediction / technical issue',
    'review': 'Other / needs review',
  };
  SupabaseClient get _client => Supabase.instance.client;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final tracking = await _client.rpc(
        'aw_report_tracking_v1',
        params: {'case_id': widget.caseId},
      );
      final locations = tracking == null
          ? await _client.rpc('aw_jurisdictions_v1') as List
          : [];
      if (!mounted) return;
      setState(() {
        _tracking = tracking == null
            ? null
            : Map<String, dynamic>.from(tracking as Map);
        _locations = locations
            .map((row) => Map<String, dynamic>.from(row as Map))
            .where((row) => row['district'] == widget.district)
            .toList();
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Organization tracking is unavailable. Your original report remains saved.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _route() async {
    if (_category == null || _location == null) return;
    setState(() => _busy = true);
    try {
      await _client.rpc(
        'aw_route_case_v1',
        params: {
          'case_id': widget.caseId,
          'category_key': _category,
          'location_id': _location,
        },
      );
      if (mounted) await _load();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Routing could not be confirmed. Refresh to check the saved report.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendReply() async {
    final message = _reply.text.trim();
    if (message.length < 3) return;
    if (_replyBody != message) {
      _replyKey = newAuthorityRequestId();
      _replyBody = message;
    }
    setState(() => _busy = true);
    try {
      await _client.rpc(
        'aw_report_reply_v1',
        params: {
          'case_id': widget.caseId,
          'expected_revision': _tracking!['revision'],
          'message': message,
          'request_id': _replyKey,
        },
      );
      if (mounted) {
        _reply.clear();
        await _load();
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Reply could not be confirmed. Refresh before retrying.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Organization tracking',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) Text(_error!),
          if (!_busy && _error == null && _tracking == null) ...[
            const Text(
              'Choose the incident category and confirm its saved district. A verified recipient is required for assignment.',
            ),
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Routing category'),
              items: categories.entries
                  .map(
                    (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _category = v),
            ),
            DropdownButtonFormField<String>(
              initialValue: _location,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Incident district / province',
              ),
              items: _locations
                  .map(
                    (e) => DropdownMenuItem(
                      value: e['id'] as String,
                      child: Text('${e['district']}, ${e['province']}'),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _location = v),
            ),
            if (_locations.isEmpty)
              const Text(
                'The incident district needs geographic review before routing.',
              ),
            FilledButton(
              onPressed: _location == null || _category == null ? null : _route,
              child: const Text('Request routing'),
            ),
          ],
          if (_tracking != null) ...[
            Text('Status: ${_tracking!['status']}'),
            Text(
              'Responsible organization: ${_tracking!['organization'] ?? 'Pending assignment'}',
            ),
            for (final event in _tracking!['events'] as List)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(event['message'] as String),
                subtitle: Text('${event['kind']} · ${event['created_at']}'),
              ),
            if (_tracking!['status'] == 'More information required') ...[
              TextField(
                controller: _reply,
                enabled: !_busy,
                maxLength: 4000,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Additional information',
                ),
              ),
              FilledButton(
                onPressed: _busy ? null : _sendReply,
                child: const Text('Send reply'),
              ),
            ],
          ],
          TextButton(
            onPressed: _busy ? null : _load,
            child: const Text('Refresh organization tracking'),
          ),
          const Text(
            'An in-app assignment is not confirmation of delivery to an external government department.',
          ),
        ],
      ),
    ),
  );
}
