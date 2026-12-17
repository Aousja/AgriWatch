import 'package:flutter/material.dart';
import '../../../core/services/record_id.dart';
import 'package:flutter/foundation.dart';
import 'package:agriwatch/core/design/app_icons.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_components.dart';
import '../../../core/design/app_design.dart';
import '../../../core/design/app_typography.dart';
import '../../advisory/advisory_screen.dart';
import '../../fields/models/farm_field.dart';
import '../../../irrigation/irrigation_launcher.dart';
import '../models/irrigation_event.dart';
import '../models/irrigation_routine.dart';
import 'watering_event_form_screen.dart';

class IrrigationScreen extends StatefulWidget {
  const IrrigationScreen({
    super.key,
    required this.fields,
    required this.selectedFieldId,
    required this.routines,
    required this.events,
    required this.onFieldSelected,
    required this.onRoutinesChanged,
    required this.onEventsChanged,
    this.storageStatus,
  });

  final List<FarmField> fields;
  final String selectedFieldId;
  final Map<String, IrrigationRoutine> routines;
  final List<IrrigationEvent> events;
  final ValueChanged<String> onFieldSelected;
  final ValueChanged<Map<String, IrrigationRoutine>> onRoutinesChanged;
  final ValueChanged<List<IrrigationEvent>> onEventsChanged;
  final ValueListenable<String?>? storageStatus;

  @override
  State<IrrigationScreen> createState() => _IrrigationScreenState();
}

enum _IrrigationView { upcoming, history }

class _IrrigationScreenState extends State<IrrigationScreen> {
  late List<FarmField> _fields = List.of(widget.fields);
  late Map<String, IrrigationRoutine> _routines = Map.of(widget.routines);
  late List<IrrigationEvent> _events = List.of(widget.events);
  late String _selectedFieldId = widget.selectedFieldId;
  _IrrigationView _view = _IrrigationView.upcoming;
  DateTime? _calendarDate;
  DateTime? _filteredDate;

  bool get _isUrdu => AppCopy.isUrdu;
  String _text(String en, String ur) => AppCopy.text(en, ur);
  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  FarmField get _field => _fields.firstWhere(
    (field) => field.id == _selectedFieldId,
    orElse: () => _fields.first,
  );
  IrrigationRoutine? get _routine => _routines[_selectedFieldId];
  List<IrrigationEvent> get _fieldEvents =>
      _events.where((event) => event.fieldId == _selectedFieldId).toList()
        ..sort(_compareEvents);
  List<IrrigationEvent> get _plannedEvents => _fieldEvents
      .where((event) => event.status == IrrigationEventStatus.planned)
      .toList();
  List<IrrigationEvent> get _visibleEvents {
    final filtered = _fieldEvents.where((event) {
      final inView = _view == _IrrigationView.upcoming
          ? event.status == IrrigationEventStatus.planned
          : event.status != IrrigationEventStatus.planned;
      return inView &&
          (_filteredDate == null || _sameDate(event.date, _filteredDate!));
    }).toList();
    return filtered..sort(_compareEvents);
  }

  @override
  void didUpdateWidget(covariant IrrigationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fields != widget.fields) _fields = List.of(widget.fields);
    if (oldWidget.routines != widget.routines) {
      _routines = Map.of(widget.routines);
    }
    if (oldWidget.events != widget.events) _events = List.of(widget.events);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
    child: Scaffold(
      appBar: AppBar(
        title: Text(_text('Irrigation planner', 'آبپاشی کا منصوبہ')),
      ),
      body: _fields.isEmpty
          ? _emptyFields()
          : ListView(
              padding: AppDesign.pagePadding.copyWith(top: 12, bottom: 30),
              children: [
                if (widget.storageStatus != null)
                  ValueListenableBuilder<String?>(
                    valueListenable: widget.storageStatus!,
                    builder: (_, message, _) => AppCard(
                      child: Text(
                        message ?? _text('Account records', 'اکاؤنٹ کا ریکارڈ'),
                      ),
                    ),
                  )
                else
                  _temporaryNotice(),
                const SizedBox(height: 12),
                _aiAdvisorCard(),
                const SizedBox(height: 18),
                _fieldPicker(),
                const SizedBox(height: 12),
                _fieldContext(_field),
                const SizedBox(height: 22),
                if (_routine == null)
                  _RoutineSetup(
                    key: ValueKey('setup-$_selectedFieldId'),
                    field: _field,
                    onSave: _saveRoutine,
                  )
                else ...[
                  _planOverview(_field, _routine!),
                  Wrap(
                    children: [
                      TextButton(
                        onPressed: _editRoutine,
                        child: Text(_text('Edit schedule', 'معمول تبدیل کریں')),
                      ),
                      TextButton(
                        onPressed: _deleteRoutine,
                        child: Text(_text('Remove schedule', 'معمول ہٹائیں')),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                _calendar(),
                const SizedBox(height: 14),
                _activityFilter(),
                if (_filteredDate != null) ...[
                  const SizedBox(height: 7),
                  _dateFilterLabel(),
                ],
                const SizedBox(height: 4),
                _eventList(),
                const SizedBox(height: 12),
                AppButton(
                  label: _text('Add a watering', 'آبپاشی شامل کریں'),
                  icon: const Icon(Iconsax.add),
                  onPressed: () => _editEvent(),
                ),
                TextButton.icon(
                  onPressed: () => _editEvent(null, true),
                  icon: const Icon(Icons.history),
                  label: Text(
                    _text('Record completed watering', 'مکمل آبپاشی درج کریں'),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => const AdvisoryScreen()),
                  ),
                  icon: const Icon(Iconsax.message_question),
                  label: Text(
                    _text('Ask Crop Advisor', 'زرعی معاون سے پوچھیں'),
                  ),
                ),
              ],
            ),
    ),
  );

  Widget _temporaryNotice() => AppCard(
    color: AppColors.greenPale,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Iconsax.info_circle, color: AppColors.greenDark, size: 19),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            _text(
              'Your routines and watering events are temporary. They will be cleared when the app restarts or your account or role changes.',
              'آپ کے معمولات اور آبپاشی کے اندراجات عارضی ہیں۔ ایپ دوبارہ شروع ہونے یا اکاؤنٹ/کردار بدلنے پر ختم ہو جائیں گے۔',
            ),
            style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                .copyWith(color: AppColors.greenDark, fontSize: 12),
          ),
        ),
      ],
    ),
  );

  Widget _fieldPicker() => DropdownButtonFormField<String>(
    initialValue: _selectedFieldId,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: _text('Selected field', 'منتخب کھیت'),
      labelStyle: _isUrdu
          ? AppTypography.urduFieldLabel
          : AppTypography.fieldLabel,
    ),
    items: [
      for (final field in _fields)
        DropdownMenuItem(value: field.id, child: Text(field.name)),
    ],
    onChanged: (fieldId) {
      if (fieldId == null) return;
      setState(() {
        _selectedFieldId = fieldId;
        _filteredDate = null;
        _calendarDate = null;
        _view = _IrrigationView.upcoming;
      });
      widget.onFieldSelected(fieldId);
    },
  );

  Widget _fieldContext(FarmField field) => AppCard(
    color: AppColors.surface,
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.greenPale,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(Icons.grass, color: AppColors.greenDark),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(field.name, style: AppTypography.title),
              const SizedBox(height: 3),
              Text(
                '${_cropName(field.crop)} · ${field.acreageLabel} ${_text('acres', 'ایکڑ')}',
                textDirection: TextDirection.ltr,
                style: AppTypography.bodyCopy.copyWith(
                  color: AppColors.inkSoft,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const Icon(Iconsax.tick_circle5, color: AppColors.greenDark),
      ],
    ),
  );

  Widget _planOverview(FarmField field, IrrigationRoutine routine) {
    final completed =
        _fieldEvents
            .where((event) => event.status == IrrigationEventStatus.completed)
            .toList()
          ..sort(_compareEvents);
    final next = _plannedEvents
        .where((event) => !_dateBefore(event.date, _today))
        .firstOrNull;
    final last = completed.isEmpty ? null : completed.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _text('YOUR WATERING ROUTINE', 'آپ کا آبپاشی کا معمول'),
          style: AppTypography.eyebrow.copyWith(
            color: AppColors.inkSoft,
            letterSpacing: _isUrdu ? 0 : 1,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          _text('Plan with your routine', 'اپنے معمول کے مطابق منصوبہ'),
          style:
              (_isUrdu ? AppTypography.urduHeroTitle : AppTypography.heroTitle)
                  .copyWith(color: AppColors.greenDark),
        ),
        const SizedBox(height: 5),
        Text(
          '${field.name} · ${_cropName(field.crop)} · ${_frequency(routine.intervalDays)}',
          style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
              .copyWith(color: AppColors.inkSoft),
        ),
        const SizedBox(height: 15),
        AppCard(
          color: const Color(0xFFEAF3F5),
          child: Row(
            children: [
              Expanded(
                child: _dateMetric(
                  _text('LAST IRRIGATION', 'پچھلی آبپاشی'),
                  last == null ? '—' : _dateLabel(last.date),
                  _text('Recorded by you', 'آپ کا درج کردہ'),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                _isUrdu ? Iconsax.arrow_left_2 : Iconsax.arrow_right_3,
                color: AppColors.blue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _dateMetric(
                  _text('NEXT PLANNED', 'اگلی طے شدہ آبپاشی'),
                  next == null ? '—' : _dateLabel(next.date),
                  next == null
                      ? _text('No upcoming plan', 'آنے والا منصوبہ نہیں')
                      : _timeLabel(next.time),
                  alignEnd: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(Iconsax.drop, color: AppColors.blue, size: 18),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  '${_methodName(routine.method)} · ${_timeLabel(routine.preferredTime)}',
                  textDirection: TextDirection.ltr,
                  style: AppTypography.bodyCopy.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dateMetric(
    String title,
    String date,
    String subtitle, {
    bool alignEnd = false,
  }) => Column(
    crossAxisAlignment: alignEnd
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: AppTypography.eyebrow.copyWith(
          color: AppColors.inkSoft,
          fontSize: 9,
          letterSpacing: _isUrdu ? 0 : .5,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        date,
        textDirection: TextDirection.ltr,
        style: AppTypography.title.copyWith(color: AppColors.ink, fontSize: 17),
      ),
      const SizedBox(height: 3),
      Text(
        subtitle,
        style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy).copyWith(
          color: AppColors.inkSoft,
          fontSize: 10,
        ),
      ),
    ],
  );

  Widget _calendar() {
    final month = _calendarDate ?? DateTime(_today.year, _today.month);
    final firstDay = DateTime(month.year, month.month, 1);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final offset = (firstDay.weekday + 6) % 7;
    final monthLabel = MaterialLocalizations.of(
      context,
    ).formatMonthYear(firstDay);
    final weekdays = _isUrdu
        ? const ['پ', 'م', 'ب', 'ج', 'ج', 'ہ', 'ا']
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  monthLabel,
                  style:
                      (_isUrdu
                              ? AppTypography.urduHeroTitle.copyWith(
                                  fontSize: 19,
                                )
                              : Theme.of(context).textTheme.titleLarge ??
                                    AppTypography.title)
                          .copyWith(color: AppColors.ink),
                ),
              ),
              IconButton(
                tooltip: _text('Previous month', 'پچھلا مہینہ'),
                onPressed: () => _shiftMonth(-1),
                icon: Icon(
                  _isUrdu ? Iconsax.arrow_right_3 : Iconsax.arrow_left_2,
                ),
              ),
              IconButton(
                tooltip: _text('Next month', 'اگلا مہینہ'),
                onPressed: () => _shiftMonth(1),
                icon: Icon(
                  _isUrdu ? Iconsax.arrow_left_2 : Iconsax.arrow_right_3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Directionality(
            textDirection: TextDirection.ltr,
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 3,
                crossAxisSpacing: 3,
                childAspectRatio: .93,
              ),
              itemCount: 7 + offset + days,
              itemBuilder: (context, index) {
                if (index < 7) {
                  return Center(
                    child: Text(
                      weekdays[index],
                      style: AppTypography.eyebrow.copyWith(
                        color: AppColors.inkSoft,
                      ),
                    ),
                  );
                }
                final dayIndex = index - 7 - offset;
                if (dayIndex < 0 || dayIndex >= days) {
                  return const SizedBox.shrink();
                }
                final date = DateTime(month.year, month.month, dayIndex + 1);
                final dayEvents = _fieldEvents
                    .where((event) => _sameDate(event.date, date))
                    .toList();
                final selected =
                    _filteredDate != null && _sameDate(_filteredDate!, date);
                final today = _sameDate(_today, date);
                return InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: () => setState(() {
                    _filteredDate = selected ? null : date;
                  }),
                  child: Container(
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.greenDark
                          : today
                          ? AppColors.greenPale
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${dayIndex + 1}',
                          style: AppTypography.bodyCopy.copyWith(
                            color: selected ? Colors.white : AppColors.ink,
                            fontSize: 12,
                            fontWeight: today || selected
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        if (dayEvents.isNotEmpty)
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected
                                  ? Colors.white
                                  : _statusColor(dayEvents.first.status),
                            ),
                          )
                        else
                          const SizedBox(height: 5),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 5,
            children: [
              _legend(_text('Planned', 'طے شدہ'), AppColors.blue),
              _legend(_text('Completed', 'مکمل'), AppColors.green),
              _legend(_text('Skipped', 'چھوڑ دی گئی'), AppColors.inkSoft),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legend(String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(label, style: AppTypography.bodyCopy.copyWith(fontSize: 10)),
    ],
  );

  Widget _activityFilter() => SegmentedButton<_IrrigationView>(
    segments: [
      ButtonSegment(
        value: _IrrigationView.upcoming,
        label: Text(_text('Upcoming', 'آنے والی')),
        icon: const Icon(Iconsax.calendar_1),
      ),
      ButtonSegment(
        value: _IrrigationView.history,
        label: Text(_text('Past activity', 'پچھلی سرگرمی')),
        icon: const Icon(Iconsax.clock),
      ),
    ],
    selected: {_view},
    onSelectionChanged: (selection) => setState(() {
      _view = selection.first;
      _filteredDate = null;
    }),
  );

  Widget _dateFilterLabel() => Row(
    children: [
      Expanded(
        child: Text(
          _dateLabel(_filteredDate!),
          textDirection: TextDirection.ltr,
          style: AppTypography.fieldLabel.copyWith(color: AppColors.ink),
        ),
      ),
      TextButton.icon(
        onPressed: () => setState(() => _filteredDate = null),
        icon: const Icon(Iconsax.close_circle, size: 17),
        label: Text(_text('Show all', 'سب دکھائیں')),
      ),
    ],
  );

  Widget _eventList() {
    final events = _visibleEvents;
    if (events.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 25),
        child: EmptyState(
          icon: Iconsax.calendar_1,
          title: _text(
            _view == _IrrigationView.upcoming
                ? 'No upcoming watering'
                : 'No past activity',
            _view == _IrrigationView.upcoming
                ? 'آنے والی آبپاشی درج نہیں'
                : 'پچھلی سرگرمی درج نہیں',
          ),
          message: _text(
            _filteredDate != null
                ? 'There is no activity on this date in the selected view.'
                : _view == _IrrigationView.upcoming
                ? 'Add a planned watering when you are ready.'
                : 'Waterings you complete or skip will appear here.',
            _filteredDate != null
                ? 'منتخب تاریخ اور منظر میں کوئی سرگرمی نہیں۔'
                : 'مکمل یا چھوڑی گئی آبپاشی یہاں نظر آئے گی۔',
          ),
        ),
      );
    }
    return Column(children: [for (final event in events) _eventCard(event)]);
  }

  Widget _eventCard(IrrigationEvent event) {
    final isPlanned = event.status == IrrigationEventStatus.planned;
    final isSkipped = event.status == IrrigationEventStatus.skipped;
    final statusText = switch (event.status) {
      IrrigationEventStatus.planned => _text('Planned by you', 'آپ کا منصوبہ'),
      IrrigationEventStatus.completed => _text('Marked completed', 'مکمل درج'),
      IrrigationEventStatus.skipped => _text('Skipped by you', 'آپ نے چھوڑا'),
    };
    final icon = switch (event.status) {
      IrrigationEventStatus.planned => Iconsax.drop,
      IrrigationEventStatus.completed => Iconsax.tick_circle,
      IrrigationEventStatus.skipped => Iconsax.close_circle,
    };
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 42,
            decoration: BoxDecoration(
              color: _statusColor(event.status).withValues(alpha: .12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _statusColor(event.status), size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _weekdayDate(event.date),
                  textDirection: TextDirection.ltr,
                  style: AppTypography.fieldLabel.copyWith(
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_timeLabel(event.time)} · ${_methodName(event.method)}',
                  textDirection: TextDirection.ltr,
                  style: AppTypography.bodyCopy.copyWith(
                    color: AppColors.inkSoft,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  statusText,
                  style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                      .copyWith(color: AppColors.inkSoft, fontSize: 10),
                ),
                if (isPlanned) ...[
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 2,
                    runSpacing: 0,
                    children: [
                      TextButton.icon(
                        onPressed: () =>
                            _setStatus(event, IrrigationEventStatus.completed),
                        icon: const Icon(Iconsax.tick_circle, size: 15),
                        label: Text(_text('Mark done', 'مکمل درج کریں')),
                      ),
                      TextButton(
                        onPressed: () => _editEvent(event),
                        child: Text(_text('Edit', 'تبدیل کریں')),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            _setStatus(event, IrrigationEventStatus.skipped),
                        icon: const Icon(Iconsax.close_circle, size: 15),
                        label: Text(_text('Skip', 'چھوڑیں')),
                      ),
                    ],
                  ),
                ] else if (isSkipped)
                  TextButton.icon(
                    onPressed: () => _editEvent(event),
                    icon: const Icon(Iconsax.calendar_1, size: 16),
                    label: Text(_text('Reschedule', 'دوبارہ طے کریں')),
                  ),
                if (event.status == IrrigationEventStatus.completed)
                  TextButton(
                    onPressed: () => _editEvent(event),
                    child: Text(_text('Edit record', 'ریکارڈ تبدیل کریں')),
                  ),
                TextButton(
                  onPressed: () => _deleteEvent(event),
                  child: Text(_text('Delete record', 'ریکارڈ حذف کریں')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyFields() => Center(
    child: Padding(
      padding: AppDesign.pagePadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.grass_outlined, size: 42, color: AppColors.green),
          const SizedBox(height: 12),
          Text(
            _text('Add a field first', 'پہلے کھیت شامل کریں'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 7),
          Text(
            _text(
              'Irrigation plans are linked to a field. Add one in Fields Management to continue.',
              'آبپاشی کا منصوبہ کھیت سے منسلک ہوتا ہے۔ جاری رکھنے کے لیے کھیتوں میں ایک کھیت شامل کریں۔',
            ),
            textAlign: TextAlign.center,
            style: AppTypography.bodyCopy.copyWith(color: AppColors.inkSoft),
          ),
          const SizedBox(height: 22),
          _aiAdvisorCard(),
        ],
      ),
    ),
  );

  /// Entry to the AI irrigation scheduler (M10): a weather-based 7-day plan
  /// checked against FAO-56 water balance, and an agent farmers can ask.
  Widget _aiAdvisorCard() => AppCard(
    color: const Color(0xFFEAF3F5),
    onTap: () => openIrrigationAdvisor(context),
    child: Row(
      children: [
        const Icon(Iconsax.cloud_sunny, color: AppColors.blue, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _text('AI irrigation advisor', 'اے آئی آبپاشی مشیر'),
                style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              Text(
                _text(
                  '7-day watering plan from the weather forecast. Ask when to irrigate, skip or wait for your canal turn.',
                  'موسم کی پیشگوئی سے 7 دن کا آبپاشی منصوبہ۔ پوچھیں کب پانی لگانا ہے، کب چھوڑنا ہے یا نہری باری کا انتظار کرنا ہے۔',
                ),
                style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                    .copyWith(color: AppColors.inkSoft, fontSize: 12),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: AppColors.inkSoft),
      ],
    ),
  );

  Future<void> _saveRoutine(IrrigationRoutine routine) async {
    final updating = _routines.containsKey(routine.fieldId);
    final nextRoutines = {..._routines, routine.fieldId: routine};
    final lastDate = _dateOnly(routine.lastIrrigationDate);
    final nextDate = routine.nextPlannedDate();
    final existing = List.of(_events);
    final fieldEvents = [
      if (!updating &&
          !_fieldEvents.any(
            (event) =>
                event.status == IrrigationEventStatus.completed &&
                _sameDate(event.date, lastDate),
          ))
        IrrigationEvent(
          id: newRecordId(),
          fieldId: routine.fieldId,
          date: lastDate,
          time: routine.preferredTime,
          method: routine.method,
          status: IrrigationEventStatus.completed,
        ),
      if (!updating &&
          !_fieldEvents.any(
            (event) => event.status == IrrigationEventStatus.planned,
          ))
        IrrigationEvent(
          id: newRecordId(),
          fieldId: routine.fieldId,
          date: nextDate,
          time: routine.preferredTime,
          method: routine.method,
          status: IrrigationEventStatus.planned,
        ),
    ];
    setState(() {
      _routines = nextRoutines;
      _events = [...existing, ...fieldEvents];
    });
    widget.onRoutinesChanged(Map.unmodifiable(_routines));
    widget.onEventsChanged(List.unmodifiable(_events));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _text(
            'Routine updated. Check account save status above.',
            'معمول تبدیل ہوگیا۔ اوپر اکاؤنٹ میں محفوظ ہونے کی حالت دیکھیں۔',
          ),
        ),
      ),
    );
  }

  Future<void> _editEvent([
    IrrigationEvent? existing,
    bool completed = false,
  ]) async {
    final result = await Navigator.of(context).push<IrrigationEvent>(
      MaterialPageRoute(
        builder: (_) => WateringEventFormScreen(
          field: _field,
          existingEvents: _fieldEvents,
          recordCompleted: completed,
          routine:
              _routine ??
              IrrigationRoutine(
                fieldId: _field.id,
                lastIrrigationDate: _today,
                intervalDays: 7,
                method: existing?.method ?? 'Canal / flood',
                preferredTime: existing?.time ?? '06:00',
              ),
          event: existing,
        ),
      ),
    );
    if (!mounted || result == null) return;
    final changed = existing == null
        ? [..._events, result]
        : _events
              .map((event) => event.id == existing.id ? result : event)
              .toList();
    _replaceEvents(changed);
  }

  void _setStatus(IrrigationEvent event, IrrigationEventStatus status) {
    if (status == IrrigationEventStatus.completed &&
        _dateOnly(event.date).isAfter(_today)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _text(
              'Edit the date to when watering occurred before marking it complete.',
              'مکمل درج کرنے سے پہلے آبپاشی کی اصل تاریخ منتخب کریں۔',
            ),
          ),
        ),
      );
      return;
    }
    final changed = _events
        .map(
          (item) => item.id == event.id ? item.copyWith(status: status) : item,
        )
        .toList();
    _replaceEvents(changed);
    final message = status == IrrigationEventStatus.completed
        ? _text('Watering marked complete.', 'آبپاشی مکمل درج ہوگئی۔')
        : _text(
            'Watering skipped. You can reschedule it from Past activity.',
            'آبپاشی چھوڑ دی گئی۔ پچھلی سرگرمی سے دوبارہ طے کرسکتے ہیں۔',
          );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _replaceEvents(List<IrrigationEvent> events) {
    setState(() => _events = events);
    widget.onEventsChanged(List.unmodifiable(_events));
  }

  Future<bool> _confirmRemoval(String title, String detail) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(detail),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_text('Cancel', 'منسوخ')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(_text('Delete', 'حذف کریں')),
            ),
          ],
        ),
      ) ==
      true;

  Future<void> _deleteEvent(IrrigationEvent event) async {
    if (!await _confirmRemoval(
          _text('Delete watering record?', 'آبپاشی کا ریکارڈ حذف کریں؟'),
          _text(
            'This record will be removed when the account save succeeds.',
            'اکاؤنٹ میں محفوظ ہونے پر یہ ریکارڈ حذف ہو جائے گا۔',
          ),
        ) ||
        !mounted) {
      return;
    }
    _replaceEvents(_events.where((item) => item.id != event.id).toList());
  }

  Future<void> _deleteRoutine() async {
    final fieldId = _selectedFieldId;
    if (!await _confirmRemoval(
          _text('Remove schedule?', 'معمول ہٹائیں؟'),
          _text(
            'Your watering records and planned events will be kept.',
            'آبپاشی کا ریکارڈ اور طے شدہ واقعات برقرار رہیں گے۔',
          ),
        ) ||
        !mounted) {
      return;
    }
    setState(() => _routines.remove(fieldId));
    widget.onRoutinesChanged(Map.unmodifiable(_routines));
  }

  Future<void> _editRoutine() async {
    final result = await Navigator.of(context).push<IrrigationRoutine>(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(_text('Edit schedule', 'معمول تبدیل کریں')),
          ),
          body: SingleChildScrollView(
            padding: AppDesign.pagePadding,
            child: _RoutineSetup(
              field: _field,
              initial: _routine,
              onSave: (value) => Navigator.pop(context, value),
            ),
          ),
        ),
      ),
    );
    if (!mounted || result == null) return;
    await _saveRoutine(result);
  }

  void _shiftMonth(int difference) {
    final current = _calendarDate ?? DateTime(_today.year, _today.month);
    setState(() {
      _calendarDate = DateTime(current.year, current.month + difference);
      _filteredDate = null;
    });
  }

  String _dateLabel(DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date);

  String _weekdayDate(DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date);

  String _timeLabel(String value) {
    final pieces = value.split(':');
    final hour = int.tryParse(pieces.firstOrNull ?? '') ?? 0;
    final minute = int.tryParse(pieces.length > 1 ? pieces[1] : '') ?? 0;
    return MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay(hour: hour, minute: minute));
  }

  String _cropName(String crop) => switch (crop) {
    'Wheat' => _text('Wheat', 'گندم'),
    'Cotton' => _text('Cotton', 'کپاس'),
    'Rice' => _text('Rice', 'چاول'),
    'Sugarcane' => _text('Sugarcane', 'گنا'),
    'Maize' => _text('Maize', 'مکئی'),
    _ => crop,
  };

  String _methodName(String method) => switch (method) {
    'Canal / flood' => _text('Canal / flood', 'نہری / سیلابی'),
    'Tube well' => _text('Tube well', 'ٹیوب ویل'),
    'Drip irrigation' => _text('Drip irrigation', 'قطرہ قطرہ آبپاشی'),
    'Sprinkler' => _text('Sprinkler', 'چھڑکاؤ'),
    _ => method,
  };

  String _frequency(int days) => _text('Every $days days', 'ہر $days دن بعد');

  Color _statusColor(IrrigationEventStatus status) => switch (status) {
    IrrigationEventStatus.planned => AppColors.blue,
    IrrigationEventStatus.completed => AppColors.green,
    IrrigationEventStatus.skipped => AppColors.inkSoft,
  };

  int _compareEvents(IrrigationEvent a, IrrigationEvent b) {
    final dateCompare = a.date.compareTo(b.date);
    return dateCompare != 0 ? dateCompare : a.time.compareTo(b.time);
  }

  bool _sameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _dateBefore(DateTime a, DateTime b) =>
      _dateOnly(a).isBefore(_dateOnly(b));

  DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}

class _RoutineSetup extends StatefulWidget {
  const _RoutineSetup({
    super.key,
    required this.field,
    required this.onSave,
    this.initial,
  });

  final FarmField field;
  final IrrigationRoutine? initial;
  final ValueChanged<IrrigationRoutine> onSave;

  @override
  State<_RoutineSetup> createState() => _RoutineSetupState();
}

class _RoutineSetupState extends State<_RoutineSetup> {
  final _lastDateController = TextEditingController();
  int _step = 0;
  int _interval = 7;
  String _method = _irrigationMethods.first;
  TimeOfDay? _preferredTime;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial == null) return;
    _lastDateController.text = _dateInput(initial.lastIrrigationDate);
    _interval = initial.intervalDays;
    _method = initial.method;
    final time = initial.preferredTime.split(':');
    _preferredTime = TimeOfDay(
      hour: int.parse(time[0]),
      minute: int.parse(time[1]),
    );
  }

  static const _intervals = [3, 5, 7, 10, 14];
  static const _irrigationMethods = [
    'Canal / flood',
    'Tube well',
    'Drip irrigation',
    'Sprinkler',
  ];

  bool get _isUrdu => AppCopy.isUrdu;
  String _text(String en, String ur) => AppCopy.text(en, ur);

  @override
  void dispose() {
    _lastDateController.dispose();
    super.dispose();
  }

  DateTime? get _lastDate => DateTime.tryParse(_lastDateController.text);

  Future<void> _pickLastDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _lastDate ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: _text('When did you last irrigate?', 'آخری آبپاشی کب کی؟'),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _lastDateController.text = _dateInput(selected);
      _error = null;
    });
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _preferredTime ?? const TimeOfDay(hour: 6, minute: 0),
      helpText: _text('Preferred irrigation time', 'آبپاشی کا پسندیدہ وقت'),
    );
    if (selected != null && mounted) setState(() => _preferredTime = selected);
  }

  String? _validateCurrentStep() {
    if (_step == 1 && _lastDate == null) {
      return _text(
        'Choose the date of your last irrigation.',
        'آخری آبپاشی کی تاریخ منتخب کریں۔',
      );
    }
    if (_step == 1 && _lastDate!.isAfter(DateTime.now())) {
      return _text(
        'Last irrigation cannot be in the future.',
        'آخری آبپاشی مستقبل کی تاریخ نہیں ہوسکتی۔',
      );
    }
    if (_step == 2 && _preferredTime == null) {
      return _text(
        'Choose your preferred time.',
        'اپنا پسندیدہ وقت منتخب کریں۔',
      );
    }
    return null;
  }

  void _continue() {
    final error = _validateCurrentStep();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _error = null;
      _step = (_step + 1).clamp(0, 3);
    });
  }

  void _back() => setState(() {
    _error = null;
    _step = (_step - 1).clamp(0, 3);
  });

  void _confirm() {
    final error = _validateCurrentStep();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final date = _lastDate!;
    final time = _preferredTime!;
    widget.onSave(
      IrrigationRoutine(
        fieldId: widget.field.id,
        lastIrrigationDate: DateTime(date.year, date.month, date.day),
        intervalDays: _interval,
        method: _method,
        preferredTime:
            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AppCard(
    color: AppColors.surface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= _step ? AppColors.green : AppColors.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              if (i != 3) const SizedBox(width: 5),
            ],
          ],
        ),
        const SizedBox(height: 18),
        Text(
          _text(
            'A SIMPLE START · STEP ${_step + 1} OF 4',
            'آسان آغاز · مرحلہ ${_step + 1} از ۴',
          ),
          style: AppTypography.eyebrow.copyWith(
            color: AppColors.inkSoft,
            letterSpacing: _isUrdu ? 0 : .8,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _stepTitle,
          style:
              (_isUrdu
                      ? AppTypography.urduHeroTitle.copyWith(fontSize: 21)
                      : Theme.of(context).textTheme.titleLarge ??
                            AppTypography.title)
                  .copyWith(color: AppColors.greenDark),
        ),
        const SizedBox(height: 7),
        Text(
          _stepDescription,
          style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
              .copyWith(color: AppColors.inkSoft),
        ),
        const SizedBox(height: 16),
        if (_step == 0)
          _fieldDetails()
        else if (_step == 1)
          _routineDetails()
        else if (_step == 2)
          _methodDetails()
        else
          _review(),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: AppColors.clay)),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            if (_step > 0) ...[
              Expanded(
                child: AppButton(
                  label: _text('Back', 'واپس'),
                  variant: AppButtonVariant.secondary,
                  onPressed: _back,
                ),
              ),
              const SizedBox(width: 9),
            ],
            Expanded(
              child: AppButton(
                label: _step == 3
                    ? _text('Confirm my routine', 'میرا معمول محفوظ کریں')
                    : _text('Continue', 'جاری رکھیں'),
                icon: Icon(
                  _step == 3 ? Iconsax.tick_circle : Iconsax.arrow_right_3,
                ),
                onPressed: _step == 3 ? _confirm : _continue,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  String get _stepTitle => switch (_step) {
    0 => _text('Start with your field', 'اپنے کھیت سے آغاز کریں'),
    1 => _text('Tell us your usual rhythm', 'اپنا معمول بتائیں'),
    2 => _text('Make it fit your day', 'اپنے دن کے مطابق وقت چنیں'),
    _ => _text('Review your routine', 'اپنے معمول کا جائزہ لیں'),
  };

  String get _stepDescription => switch (_step) {
    0 => _text(
      'This plan is for the field you selected above.',
      'یہ منصوبہ اوپر منتخب کیے گئے کھیت کے لیے ہے۔',
    ),
    1 => _text(
      'Record your last irrigation and your usual interval.',
      'آخری آبپاشی اور معمول کے وقفے کا اندراج کریں۔',
    ),
    2 => _text(
      'Choose the method and preferred time you use.',
      'اپنا آبپاشی کا طریقہ اور پسندیدہ وقت منتخب کریں۔',
    ),
    _ => _text(
      'Confirm the farmer-recorded details below.',
      'نیچے درج اپنے معمول کی تصدیق کریں۔',
    ),
  };

  Widget _fieldDetails() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(widget.field.name, style: AppTypography.title),
      const SizedBox(height: 5),
      Text(
        '${_cropName(widget.field.crop)} · ${widget.field.acreageLabel} ${_text('acres', 'ایکڑ')}',
        textDirection: TextDirection.ltr,
        style: AppTypography.bodyCopy.copyWith(color: AppColors.inkSoft),
      ),
      const SizedBox(height: 12),
      Text(
        _text(
          'The field ID is shared with Fields Management.',
          'یہی کھیتوں کے انتظام والا کھیت استعمال ہوگا۔',
        ),
        style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy).copyWith(
          color: AppColors.inkSoft,
          fontSize: 11,
        ),
      ),
    ],
  );

  Widget _routineDetails() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        _text('When did you last irrigate?', 'آخری آبپاشی کب کی؟'),
        style: _labelStyle,
      ),
      const SizedBox(height: 6),
      OutlinedButton.icon(
        onPressed: _pickLastDate,
        icon: const Icon(Iconsax.calendar_1),
        label: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            _lastDate == null
                ? _text('Choose date', 'تاریخ منتخب کریں')
                : _formatDate(_lastDate!),
            textDirection: TextDirection.ltr,
          ),
        ),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      ),
      const SizedBox(height: 17),
      Text(
        _text(
          'How often do you usually water?',
          'عام طور پر کتنے دن بعد پانی دیتے ہیں؟',
        ),
        style: _labelStyle,
      ),
      const SizedBox(height: 7),
      DropdownButtonFormField<int>(
        initialValue: _interval,
        isExpanded: true,
        items: [
          for (final days in {..._intervals, _interval})
            DropdownMenuItem(value: days, child: Text(_frequency(days))),
        ],
        onChanged: (value) => setState(() => _interval = value ?? 7),
      ),
      const SizedBox(height: 10),
      _infoText(
        _text(
          'This records your routine. It is not an AI recommendation.',
          'یہ آپ کا درج کردہ معمول ہے، اے آئی کی سفارش نہیں۔',
        ),
      ),
    ],
  );

  Widget _methodDetails() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(_text('Irrigation method', 'آبپاشی کا طریقہ'), style: _labelStyle),
      const SizedBox(height: 7),
      DropdownButtonFormField<String>(
        initialValue: _method,
        isExpanded: true,
        items: [
          for (final method in {..._irrigationMethods, _method})
            DropdownMenuItem(value: method, child: Text(_methodName(method))),
        ],
        onChanged: (value) => setState(() => _method = value ?? _method),
      ),
      const SizedBox(height: 17),
      Text(
        _text('Your preferred watering time', 'آبپاشی کا پسندیدہ وقت'),
        style: _labelStyle,
      ),
      const SizedBox(height: 7),
      OutlinedButton.icon(
        onPressed: _pickTime,
        icon: const Icon(Iconsax.clock),
        label: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            _preferredTime == null
                ? _text('Choose time', 'وقت منتخب کریں')
                : MaterialLocalizations.of(
                    context,
                  ).formatTimeOfDay(_preferredTime!),
            textDirection: TextDirection.ltr,
          ),
        ),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      ),
      const SizedBox(height: 11),
      _infoText(
        _text(
          'For weather-based advice, open the AI irrigation advisor on the planner screen.',
          'موسم پر مبنی مشورے کے لیے منصوبہ اسکرین پر اے آئی آبپاشی مشیر کھولیں۔',
        ),
      ),
    ],
  );

  Widget _review() {
    final date = _lastDate;
    final time = _preferredTime;
    return AppCard(
      color: const Color(0xFFEAF3F5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _text('YOUR RECORDED ROUTINE', 'آپ کا درج کردہ معمول'),
            style: AppTypography.eyebrow.copyWith(color: AppColors.inkSoft),
          ),
          const SizedBox(height: 10),
          _reviewRow(_text('Field', 'کھیت'), widget.field.name),
          _reviewRow(
            _text('Crop and area', 'فصل اور رقبہ'),
            '${_cropName(widget.field.crop)} · ${widget.field.acreageLabel} ${_text('acres', 'ایکڑ')}',
          ),
          _reviewRow(
            _text('Last irrigation', 'آخری آبپاشی'),
            date == null ? '—' : _formatDate(date),
          ),
          _reviewRow(
            _text('Usual interval', 'معمول کا وقفہ'),
            _frequency(_interval),
          ),
          _reviewRow(_text('Method', 'طریقہ'), _methodName(_method)),
          _reviewRow(
            _text('Preferred time', 'پسندیدہ وقت'),
            time == null
                ? '—'
                : MaterialLocalizations.of(context).formatTimeOfDay(time),
          ),
          const SizedBox(height: 7),
          _infoText(
            _text(
              'You can edit or skip planned waterings later. This plan is a record of your routine, not model advice.',
              'بعد میں طے شدہ آبپاشی تبدیل یا چھوڑ سکتے ہیں۔ یہ آپ کے معمول کا ریکارڈ ہے، ماڈل کی سفارش نہیں۔',
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodyCopy.copyWith(color: AppColors.inkSoft),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.fieldLabel.copyWith(color: AppColors.ink),
          ),
        ),
      ],
    ),
  );

  Widget _infoText(String text) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Iconsax.info_circle, size: 16, color: AppColors.blue),
      const SizedBox(width: 7),
      Expanded(
        child: Text(
          text,
          style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
              .copyWith(color: AppColors.inkSoft, fontSize: 11),
        ),
      ),
    ],
  );

  TextStyle get _labelStyle =>
      _isUrdu ? AppTypography.urduFieldLabel : AppTypography.fieldLabel;

  String _formatDate(DateTime date) =>
      MaterialLocalizations.of(context).formatMediumDate(date);
  String _dateInput(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  String _frequency(int days) => _text('Every $days days', 'ہر $days دن بعد');
  String _cropName(String crop) => switch (crop) {
    'Wheat' => _text('Wheat', 'گندم'),
    'Cotton' => _text('Cotton', 'کپاس'),
    'Rice' => _text('Rice', 'چاول'),
    'Sugarcane' => _text('Sugarcane', 'گنا'),
    'Maize' => _text('Maize', 'مکئی'),
    _ => crop,
  };
  String _methodName(String method) => switch (method) {
    'Canal / flood' => _text('Canal / flood', 'نہری / سیلابی'),
    'Tube well' => _text('Tube well', 'ٹیوب ویل'),
    'Drip irrigation' => _text('Drip irrigation', 'قطرہ قطرہ آبپاشی'),
    'Sprinkler' => _text('Sprinkler', 'چھڑکاؤ'),
    _ => method,
  };
}
