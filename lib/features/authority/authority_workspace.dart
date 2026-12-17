import 'package:flutter/material.dart';
import 'dart:math';
import '../predictions/predictions_screens.dart';
import '../../core/design/app_design.dart';
import '../explore/explore_screen.dart';
import '../profile/models/user_profile.dart';
import '../profile/screens/profile_screen.dart';
import 'authority_repository.dart';

class AuthorityWorkspace extends StatefulWidget {
  const AuthorityWorkspace({
    super.key,
    required this.profile,
    this.repository,
    this.onProfileUpdated,
  });
  final UserProfile profile;
  final AuthorityRepository? repository;
  final VoidCallback? onProfileUpdated;
  @override
  State<AuthorityWorkspace> createState() => _AuthorityWorkspaceState();
}

class _AuthorityWorkspaceState extends State<AuthorityWorkspace>
    with WidgetsBindingObserver {
  late final AuthorityRepository _repository =
      widget.repository ?? SupabaseAuthorityRepository();
  List<AuthorityMembership> _memberships = [];
  List<Map<String, dynamic>> _cases = [], _notifications = [];
  AuthorityMembership? _member;
  bool _loading = true;
  String? _error;
  int _tab = 0, _generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load({String? selected}) async {
    final generation = ++_generation;
    final wanted = selected ?? _member?.id;
    setState(() {
      _loading = true;
      _error = null;
      _cases = [];
      _notifications = [];
      _member = null;
    });
    try {
      final memberships = await _repository.memberships();
      final member =
          memberships.where((m) => m.id == wanted).firstOrNull ??
          memberships.firstOrNull;
      final cases = member == null
          ? <Map<String, dynamic>>[]
          : await _repository.cases(member.id);
      final notifications = member == null
          ? <Map<String, dynamic>>[]
          : await _repository.notifications(member.id);
      if (!mounted || generation != _generation) return;
      setState(() {
        _memberships = memberships;
        _member = member;
        _cases = cases;
        _notifications = notifications;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _memberships = [];
        _error =
            'Your organization workspace is unavailable. Refresh to check access again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.profile.name?.trim().split(RegExp(r'\s+')).firstOrNull;
    final member = _member;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Authority / Organization'),
        actions: [
          IconButton(
            tooltip: 'Predictions',
            icon: const Icon(Icons.insights_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PredictionsHubScreen(profile: widget.profile),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Refresh access',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: switch (_tab) {
        1 => ExploreScreen(profile: widget.profile),
        3 => ProfileScreen(
          profile: widget.profile,
          onProfileUpdated: widget.onProfileUpdated,
        ),
        _ =>
          _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? _notice(_error!, retry: true)
              : member == null
              ? _notice(
                  'Institutional access is not active. Pending or rejected requests do not grant case access. Check your request in Profile → Account & Security.',
                )
              : ListView(
                  padding: AppDesign.pagePadding.copyWith(top: 16, bottom: 24),
                  children: [
                    if (_memberships.length > 1)
                      DropdownButtonFormField<String>(
                        initialValue: member.id,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Organization membership',
                        ),
                        items: _memberships
                            .map(
                              (m) => DropdownMenuItem(
                                value: m.id,
                                child: Text(
                                  '${m.organization} — ${m.jurisdiction}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) _load(selected: value);
                        },
                      ),
                    if (_tab == 0) ...[
                      Text(
                        name == null || name.isEmpty
                            ? 'Welcome'
                            : 'Welcome, $name',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      _panel(
                        member.organization,
                        '${member.designation}\n${member.jurisdiction}',
                      ),
                      _panel(
                        'Assigned complaints',
                        '${_cases.where((c) => c['assigned'] == true).length} currently accessible assignments',
                      ),
                      FilledButton(
                        onPressed: () => setState(() => _tab = 2),
                        child: const Text('View cases'),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Notifications',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (_notifications.isEmpty)
                        const Text('No recorded notifications.'),
                      for (final item in _notifications)
                        _panel(
                          item['message'] as String,
                          item['created_at'] as String? ?? '',
                        ),
                      if (member.capabilities.contains('alert.manage'))
                        _panel(
                          'Alert management',
                          'Use the protected web workspace for authorized alert operations.',
                        ),
                      if (member.capabilities.contains('analytics.read'))
                        _panel(
                          'Regional intelligence',
                          'Explore environmental monitoring here. Advanced analytics are available through authorized web workflows.',
                        ),
                    ] else ...[
                      Text(
                        'Cases',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text('${member.organization} · ${member.jurisdiction}'),
                      const SizedBox(height: 12),
                      if (_cases.isEmpty)
                        const Text(
                          'No cases are currently assigned or available within your authorized scope.',
                        ),
                      for (final report in _cases)
                        Card(
                          child: ListTile(
                            title: Text(
                              '${report['ref']} · ${report['category']}',
                            ),
                            subtitle: Text(
                              '${report['district']}\n${report['status']}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AuthorityCaseScreen(
                                    membership: member,
                                    report: report,
                                    repository: _repository,
                                  ),
                                ),
                              );
                              if (mounted) _load();
                            },
                          ),
                        ),
                    ],
                  ],
                ),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            label: 'Cases',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _notice(String message, {bool retry = false}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (retry) TextButton(onPressed: _load, child: const Text('Retry')),
        ],
      ),
    ),
  );
  Widget _panel(String title, String detail) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(detail),
        ],
      ),
    ),
  );
}

class AuthorityCaseScreen extends StatefulWidget {
  const AuthorityCaseScreen({
    super.key,
    required this.membership,
    required this.report,
    required this.repository,
  });
  final AuthorityMembership membership;
  final Map<String, dynamic> report;
  final AuthorityRepository repository;
  @override
  State<AuthorityCaseScreen> createState() => _AuthorityCaseScreenState();
}

class _AuthorityCaseScreenState extends State<AuthorityCaseScreen> {
  late Map<String, dynamic> _report = widget.report;
  bool _busy = false, _accessLost = false;
  String? _error;
  final _message = TextEditingController();
  String? _pendingKey, _pendingAction, _pendingMessage, _pendingDestination;
  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _act(String action) async {
    String? destination;
    if (_message.text.trim().length < 3) {
      setState(
        () => _error = 'Enter a response or reason (at least 3 characters).',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (['refer', 'escalate', 'assign'].contains(action)) {
        final rows = await widget.repository.destinations(
          widget.membership.id,
          _report['id'] as String,
          action,
        );
        if (!mounted) return;
        if (rows.isEmpty) {
          setState(
            () => _error =
                'No verified authorized recipient is available. The current assignment is retained.',
          );
          return;
        }
        destination = await showDialog<String>(
          context: context,
          builder: (context) => SimpleDialog(
            title: const Text('Verified recipient'),
            children: rows
                .map(
                  (row) => SimpleDialogOption(
                    onPressed: () =>
                        Navigator.pop(context, row['id'] as String),
                    child: Text(
                      '${row['organization']} · ${row['jurisdiction']}',
                    ),
                  ),
                )
                .toList(),
          ),
        );
        if (destination == null) return;
      }
      final message = _message.text.trim();
      if (_pendingAction != action ||
          _pendingMessage != message ||
          _pendingDestination != destination) {
        _pendingKey = newAuthorityRequestId();
        _pendingAction = action;
        _pendingMessage = message;
        _pendingDestination = destination;
      }
      await widget.repository.act(
        membership: widget.membership.id,
        caseId: _report['id'] as String,
        revision: _report['revision'] as int,
        action: action,
        message: message,
        requestId: _pendingKey!,
        destination: destination,
      );
      final rows = await widget.repository.cases(widget.membership.id);
      if (!mounted) return;
      final current = rows
          .where((row) => row['id'] == _report['id'])
          .firstOrNull;
      setState(() {
        if (current == null) {
          _accessLost = true;
        } else {
          _report = current;
        }
        _message.clear();
        _pendingKey = null;
        _pendingAction = null;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'The action could not be confirmed. Return to Cases and refresh access before continuing.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_report['ref'] as String)),
    body: _accessLost
        ? const Center(
            child: Text('This case is no longer assigned or accessible.'),
          )
        : ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                _report['category'] as String,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text('${_report['district']} · ${_report['status']}'),
              Text(
                'Responsible organization: ${_report['organization'] ?? 'Pending assignment'}',
              ),
              const SizedBox(height: 16),
              Text(_report['description'] as String),
              const SizedBox(height: 20),
              const Text('Recorded history and responses'),
              for (final event in _report['events'] as List? ?? [])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(event['message'] as String),
                  subtitle: Text('${event['kind']} · ${event['created_at']}'),
                ),
              if (authorityActions(widget.membership, _report).isNotEmpty) ...[
                TextField(
                  controller: _message,
                  enabled: !_busy,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 4000,
                  decoration: const InputDecoration(
                    labelText: 'Reporter-visible response or reason',
                  ),
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                Wrap(
                  spacing: 8,
                  children: authorityActions(widget.membership, _report).entries
                      .map(
                        (entry) => OutlinedButton(
                          onPressed: _busy ? null : () => _act(entry.key),
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                ),
                if (_busy) const LinearProgressIndicator(),
                const Text(
                  'A recorded referral request is not confirmation of external government delivery.',
                ),
              ],
            ],
          ),
  );
}

String newAuthorityRequestId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
