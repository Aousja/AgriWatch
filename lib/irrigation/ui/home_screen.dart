import 'package:flutter/material.dart';

import '../api/irrigation_api.dart';
import '../api/models.dart';
import 'agent_screen.dart';
import 'farm_form_screen.dart';
import 'strings.dart';

const actionColors = {
  'irrigate': Color(0xFF1F6F8B),
  'reduce': Color(0xFF3A8FB7),
  'skip': Color(0xFF2E7D32),
  'wait_for_canal': Color(0xFF6D4C41),
  'stress_warning': Color(0xFFC62828),
  'no_crop': Colors.grey,
};

const actionIcons = {
  'irrigate': Icons.water_drop,
  'reduce': Icons.opacity,
  'skip': Icons.check_circle_outline,
  'wait_for_canal': Icons.schedule,
  'stress_warning': Icons.warning_amber,
  'no_crop': Icons.grass,
};

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.api,
    required this.farm,
    required this.language,
    this.autoCreated = false,
  });

  final IrrigationApi api;
  final Farm farm;
  final ValueNotifier<String> language;

  /// True when the farm was set up automatically and still needs checking.
  final bool autoCreated;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Farm _farm = widget.farm;
  late bool _autoCreated = widget.autoCreated;
  PlanResult? _plan;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final plan = await widget.api.plan(_farm.id);
      if (mounted) setState(() => _plan = plan);
    } on ApiFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _log(S s, {DateTime? day}) async {
    try {
      await widget.api.logIrrigation(_farm.id, day ?? DateTime.now());
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(s.t('logged'))));
      await _load();
    } on ApiFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _pickLastIrrigation(S s) async {
    final picked = await showDatePicker(
      context: context,
      helpText: s.t('last_irrigation'),
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now(),
    );
    if (picked != null) await _log(s, day: picked);
  }

  Future<void> _editFarm() async {
    final farm = await Navigator.of(context).push<Farm>(
      MaterialPageRoute(
        builder: (_) => FarmFormScreen(
          api: widget.api,
          language: widget.language,
          farm: _farm,
        ),
      ),
    );
    if (farm != null) {
      setState(() {
        _farm = farm;
        _autoCreated = false;
      });
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: widget.language,
      builder: (context, lang, _) {
        final s = S(lang);
        final plan = _plan;
        return Directionality(
          textDirection: s.direction,
          child: Scaffold(
            appBar: AppBar(
              title: Text('${s.t(_farm.crop)} · ${_farm.district}'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: _editFarm,
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton.extended(
              icon: const Icon(Icons.smart_toy_outlined),
              label: Text(s.t('ask_agent')),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AgentScreen(
                    api: widget.api,
                    farm: _farm,
                    language: widget.language,
                  ),
                ),
              ),
            ),
            body: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  FarmDetailsCard(
                    farm: _farm,
                    s: s,
                    autoCreated: _autoCreated,
                    onEdit: _editFarm,
                  ),
                  const SizedBox(height: 12),
                  if (_loading && plan == null)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  if (_error != null) ...[
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                    TextButton(onPressed: _load, child: Text(s.t('retry'))),
                  ],
                  if (plan != null) ...[
                    TodayCard(day: plan.days.first, s: s),
                    if (plan.askLastIrrigation)
                      Card(
                        color: Colors.amber.shade50,
                        child: ListTile(
                          leading: const Icon(Icons.info_outline),
                          title: Text(s.t('low_confidence')),
                          trailing: const Icon(Icons.calendar_month),
                          onTap: () => _pickLastIrrigation(s),
                        ),
                      ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.water_drop_outlined),
                      label: Text(s.t('log_irrigation')),
                      onPressed: () => _log(s),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.t('next_7_days'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (final d in plan.days.skip(1)) DayTile(day: d, s: s),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class TodayCard extends StatelessWidget {
  const TodayCard({super.key, required this.day, required this.s});
  final PlanDay day;
  final S s;

  @override
  Widget build(BuildContext context) {
    final color = actionColors[day.action] ?? Colors.grey;
    final a = day.amounts;
    return Card(
      color: color.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.t('today'), style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(actionIcons[day.action], color: color, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.t(day.action),
                    style: Theme.of(
                      context,
                    ).textTheme.headlineSmall?.copyWith(color: color),
                  ),
                ),
              ],
            ),
            if (a != null) ...[
              const SizedBox(height: 8),
              Text(
                '${a.grossInches} ${s.t('inches')}  (${a.grossMm} mm)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (a.hours != null) Text('${a.hours} ${s.t('hours')}'),
            ],
            if (day.daysUntilNeeded != null)
              Text('${s.t('needed_in')} ${day.daysUntilNeeded} ${s.t('days')}'),
            const SizedBox(height: 8),
            Text(
              'ET₀ ${day.et0} mm · ETc ${day.etc} mm · ${s.t('rain')} ${day.rain} mm',
              style: const TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class DayTile extends StatelessWidget {
  const DayTile({super.key, required this.day, required this.s});
  final PlanDay day;
  final S s;

  @override
  Widget build(BuildContext context) {
    final color = actionColors[day.action] ?? Colors.grey;
    final a = day.amounts;
    final outlook = day.confidence == 'outlook';
    return ListTile(
      leading: Icon(actionIcons[day.action], color: color),
      title: Text('${s.weekday(day.date.weekday - 1)} · ${s.t(day.action)}'),
      subtitle: Text(
        [
          if (a != null) '${a.grossInches} ${s.t('inches')}',
          if (day.rain > 0) '${s.t('rain')} ${day.rain} mm',
          if (day.canalTurnToday) s.t('canal'),
          if (outlook) '(${s.t('outlook')})',
        ].join(' · '),
      ),
      trailing: Text(isoDate(day.date).substring(5)),
    );
  }
}

/// The farm the plan is for, with an Edit button. After automatic setup it
/// asks the farmer to check the details that were assumed.
class FarmDetailsCard extends StatelessWidget {
  const FarmDetailsCard({
    super.key,
    required this.farm,
    required this.s,
    required this.onEdit,
    this.autoCreated = false,
  });

  final Farm farm;
  final S s;
  final VoidCallback onEdit;
  final bool autoCreated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget row(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.black54),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
    final source = farm.waterSource;
    final usesCanal = source == 'canal' || source == 'canal_and_tubewell';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.t('farm_details'),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(s.t('edit')),
                ),
              ],
            ),
            row(Icons.location_on_outlined, farm.district),
            row(
              Icons.grass,
              '${s.t(farm.crop)} · ${s.t('sown')} ${isoDate(farm.sowingDate)} · ${farm.areaAcres} ${s.t('acres')}',
            ),
            row(
              Icons.water_drop_outlined,
              [
                s.t(farm.soilTexture),
                s.t(source),
                if (usesCanal && farm.canalTurnWeekday != null)
                  s.weekday(farm.canalTurnWeekday!),
              ].join(' · '),
            ),
            if (autoCreated) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsetsDirectional.only(end: 8),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(s.t('auto_setup_note')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
