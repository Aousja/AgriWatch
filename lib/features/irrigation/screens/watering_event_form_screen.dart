import 'package:flutter/material.dart';
import '../../../core/services/record_id.dart';
import 'package:agriwatch/core/design/app_icons.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_components.dart';
import '../../../core/design/app_design.dart';
import '../../../core/design/unsaved_changes_guard.dart';
import '../../../core/design/app_typography.dart';
import '../../fields/models/farm_field.dart';
import '../models/irrigation_event.dart';
import '../models/irrigation_routine.dart';

class WateringEventFormScreen extends StatefulWidget {
  const WateringEventFormScreen({
    super.key,
    required this.field,
    required this.existingEvents,
    required this.routine,
    this.event,
    this.recordCompleted = false,
  });

  final FarmField field;
  final List<IrrigationEvent> existingEvents;
  final IrrigationRoutine routine;
  final IrrigationEvent? event;
  final bool recordCompleted;

  @override
  State<WateringEventFormScreen> createState() =>
      _WateringEventFormScreenState();
}

class _WateringEventFormScreenState extends State<WateringEventFormScreen> {
  late DateTime _date =
      widget.event?.date ??
      (widget.recordCompleted
          ? DateUtils.dateOnly(DateTime.now())
          : _routineDate());
  late TimeOfDay _time = _parseTime(
    widget.event?.time ?? widget.routine.preferredTime,
  );
  late String _method = widget.event?.method ?? widget.routine.method;
  String? _error;
  bool get _completed =>
      widget.recordCompleted ||
      widget.event?.status == IrrigationEventStatus.completed;
  late final DateTime _initialDate;
  late final TimeOfDay _initialTime;
  late final String _initialMethod;

  @override
  void initState() {
    super.initState();
    _initialDate = _date;
    _initialTime = _time;
    _initialMethod = _method;
  }

  bool get _isUrdu => AppCopy.isUrdu;
  String _text(String en, String ur) => AppCopy.text(en, ur);

  DateTime _routineDate() {
    final next = widget.routine.nextPlannedDate();
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    return next.isBefore(todayDate) ? todayDate : next;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: _completed
          ? (_date.isAfter(today) ? today : _date)
          : (_date.isBefore(today) ? today : _date),
      firstDate: _completed ? DateTime(1900) : today,
      lastDate: _completed ? today : DateTime(now.year + 20),
      helpText: _text('Watering date', 'آبپاشی کی تاریخ'),
    );
    if (selected != null && mounted) {
      setState(() {
        _date = selected;
        _error = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: _text('Watering time', 'آبپاشی کا وقت'),
    );
    if (selected != null && mounted) {
      setState(() {
        _time = selected;
        _error = null;
      });
    }
  }

  void _save() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(_date.year, _date.month, _date.day);
    if (!_completed && date.isBefore(today) ||
        _completed && date.isAfter(today)) {
      setState(
        () => _error = _text(
          _completed
              ? 'Completed watering cannot be in the future.'
              : 'Choose today or a future date.',
          _completed
              ? 'مکمل آبپاشی مستقبل کی تاریخ نہیں ہوسکتی۔'
              : 'آج یا مستقبل کی تاریخ منتخب کریں۔',
        ),
      );
      return;
    }
    final time =
        '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';
    final duplicate = widget.existingEvents.any(
      (event) =>
          event.id != widget.event?.id &&
          event.status == IrrigationEventStatus.planned &&
          _sameDate(event.date, date) &&
          event.time == time,
    );
    if (!_completed && duplicate) {
      setState(
        () => _error = _text(
          'There is already a planned watering at this date and time.',
          'اس تاریخ اور وقت پر آبپاشی پہلے سے طے ہے۔',
        ),
      );
      return;
    }
    Navigator.of(context).pop(
      IrrigationEvent(
        id: widget.event?.id ?? newRecordId(),
        fieldId: widget.field.id,
        date: date,
        time: time,
        method: _method,
        status: _completed
            ? IrrigationEventStatus.completed
            : IrrigationEventStatus.planned,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
    child: UnsavedChangesGuard(
      hasChanges: () =>
          _date != _initialDate ||
          _time != _initialTime ||
          _method != _initialMethod,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _completed
                ? _text('Record completed watering', 'مکمل آبپاشی درج کریں')
                : widget.event == null
                ? _text('Plan a watering', 'آبپاشی طے کریں')
                : widget.event!.status == IrrigationEventStatus.skipped
                ? _text('Reschedule watering', 'آبپاشی دوبارہ طے کریں')
                : _text('Edit watering', 'آبپاشی تبدیل کریں'),
          ),
        ),
        body: ListView(
          padding: AppDesign.pagePadding.copyWith(top: 14, bottom: 28),
          children: [
            Text(
              '${widget.field.name} · ${_cropName(widget.field.crop)}',
              style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                  .copyWith(color: AppColors.inkSoft),
            ),
            const SizedBox(height: 18),
            _labeledButton(
              label: _text('Watering date', 'آبپاشی کی تاریخ'),
              value: MaterialLocalizations.of(context).formatMediumDate(_date),
              icon: Iconsax.calendar_1,
              onPressed: _pickDate,
            ),
            const SizedBox(height: 17),
            _labeledButton(
              label: _text('Time', 'وقت'),
              value: MaterialLocalizations.of(context).formatTimeOfDay(_time),
              icon: Iconsax.clock,
              onPressed: _pickTime,
            ),
            const SizedBox(height: 17),
            Text(
              _text('Irrigation method', 'آبپاشی کا طریقہ'),
              style: _isUrdu
                  ? AppTypography.urduFieldLabel
                  : AppTypography.fieldLabel,
            ),
            const SizedBox(height: 7),
            DropdownButtonFormField<String>(
              initialValue: _method,
              isExpanded: true,
              items: [
                for (final method in {
                  'Canal / flood',
                  'Tube well',
                  'Drip irrigation',
                  'Sprinkler',
                  _method,
                })
                  DropdownMenuItem(
                    value: method,
                    child: Text(_methodName(method)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _method = value);
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 13),
              Text(_error!, style: const TextStyle(color: AppColors.clay)),
            ],
            const SizedBox(height: 24),
            AppButton(
              label: _text('Save watering', 'آبپاشی محفوظ کریں'),
              icon: const Icon(Iconsax.tick_circle),
              onPressed: _save,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(_text('Cancel', 'منسوخ کریں')),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _labeledButton({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onPressed,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: _isUrdu
            ? AppTypography.urduFieldLabel
            : AppTypography.fieldLabel,
      ),
      const SizedBox(height: 7),
      OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(value, textDirection: TextDirection.ltr),
        ),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      ),
    ],
  );

  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts.first) ?? 6,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0,
    );
  }

  bool _sameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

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
