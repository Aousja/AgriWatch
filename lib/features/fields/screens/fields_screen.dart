import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:agriwatch/core/design/app_icons.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_components.dart';
import '../../../core/design/app_design.dart';
import '../../../core/design/app_typography.dart';
import '../models/farm_field.dart';
import 'field_form_screen.dart';

class FieldsScreen extends StatefulWidget {
  const FieldsScreen({
    super.key,
    required this.initialFields,
    required this.initialSelectedFieldId,
    required this.onFieldSelected,
    required this.onFieldAdded,
    required this.onFieldUpdated,
    required this.onFieldDeleted,
    this.storageStatus,
  });

  final List<FarmField> initialFields;
  final String? initialSelectedFieldId;
  final ValueChanged<String> onFieldSelected;
  final ValueChanged<FarmField> onFieldAdded;
  final ValueChanged<FarmField> onFieldUpdated;
  final ValueChanged<String> onFieldDeleted;
  final ValueListenable<String?>? storageStatus;

  @override
  State<FieldsScreen> createState() => _FieldsScreenState();
}

class _FieldsScreenState extends State<FieldsScreen> {
  late List<FarmField> _fields = List.of(widget.initialFields);
  String? _selectedFieldId;

  bool get _isUrdu => AppCopy.isUrdu;

  String _text(String english, String urdu) => AppCopy.text(english, urdu);

  @override
  void initState() {
    super.initState();
    _selectedFieldId = widget.initialSelectedFieldId;
  }

  Future<void> _addField() async {
    final field = await Navigator.of(context).push<FarmField>(
      MaterialPageRoute(
        builder: (_) => FieldFormScreen(existingFields: _fields),
      ),
    );
    if (!mounted || field == null) return;
    setState(() {
      _fields = [..._fields, field];
      _selectedFieldId = field.id;
    });
    widget.onFieldAdded(field);
    widget.onFieldSelected(field.id);
  }

  void _selectField(FarmField field) {
    setState(() => _selectedFieldId = field.id);
    widget.onFieldSelected(field.id);
  }

  Future<void> _editField(FarmField field) async {
    final edited = await Navigator.of(context).push<FarmField>(
      MaterialPageRoute(
        builder: (_) =>
            FieldFormScreen(existingFields: _fields, initialField: field),
      ),
    );
    if (!mounted || edited == null) return;
    setState(
      () => _fields = [
        for (final item in _fields)
          if (item.id == edited.id) edited else item,
      ],
    );
    widget.onFieldUpdated(edited);
  }

  Future<void> _deleteField(FarmField field) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_text('Delete field?', 'کھیت حذف کریں؟')),
        content: Text(
          _text(
            'This deletes the field and its associated watering records when the account save succeeds.',
            'اکاؤنٹ میں محفوظ ہونے پر یہ کھیت اور اس کی آبپاشی کا متعلقہ ریکارڈ حذف ہو جائے گا۔',
          ),
        ),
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
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _fields = _fields.where((item) => item.id != field.id).toList();
      if (_selectedFieldId == field.id) {
        _selectedFieldId = _fields.firstOrNull?.id;
      }
    });
    widget.onFieldDeleted(field.id);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
    child: Scaffold(
      appBar: AppBar(
        title: Text(_text('Farm fields', 'میرے کھیت')),
        leading: const BackButton(),
      ),
      body: ListView(
        padding: AppDesign.pagePadding.copyWith(top: 12, bottom: 28),
        children: [
          Text(
            _text('YOUR FARMING WORLD', 'آپ کی زرعی دنیا'),
            style: AppTypography.eyebrow.copyWith(
              color: AppColors.inkSoft,
              letterSpacing: _isUrdu ? 0 : 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _text('Choose a field', 'کھیت منتخب کریں'),
            style:
                (_isUrdu
                        ? AppTypography.urduHeroTitle
                        : AppTypography.heroTitle)
                    .copyWith(color: AppColors.greenDark),
          ),
          const SizedBox(height: 8),
          Text(
            _text(
              'Select the field you want to keep active during this app session.',
              'اس ایپ سیشن میں فعال رکھنے کے لیے کھیت منتخب کریں۔',
            ),
            style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                .copyWith(color: AppColors.inkSoft),
          ),
          const SizedBox(height: 16),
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
            _temporaryDataNotice(),
          const SizedBox(height: 18),
          if (_fields.isEmpty)
            _emptyState()
          else ...[
            AppSectionHeader(title: _text('Your fields', 'آپ کے کھیت')),
            const SizedBox(height: 10),
            for (final field in _fields) ...[
              _fieldCard(field),
              const SizedBox(height: 10),
            ],
          ],
          AppButton(
            label: _text('Add another field', 'ایک اور کھیت شامل کریں'),
            icon: const Icon(Iconsax.add),
            onPressed: _addField,
          ),
        ],
      ),
    ),
  );

  Widget _temporaryDataNotice() => AppCard(
    color: AppColors.greenPale,
    padding: const EdgeInsets.all(14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Iconsax.info_circle, color: AppColors.greenDark, size: 19),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            _text(
              'Fields added here are temporary and will be cleared when the app restarts. They are not saved to your account.',
              'یہاں شامل کیے گئے کھیت عارضی ہیں اور ایپ دوبارہ شروع ہونے پر ختم ہو جائیں گے۔ یہ آپ کے اکاؤنٹ میں محفوظ نہیں ہوتے۔',
            ),
            style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                .copyWith(color: AppColors.greenDark),
          ),
        ),
      ],
    ),
  );

  Widget _emptyState() => AppCard(
    padding: EdgeInsets.zero,
    child: EmptyState(
      icon: Icons.grass_outlined,
      title: _text('No fields added yet', 'ابھی کوئی کھیت شامل نہیں'),
      message: _text(
        'Add a field name, crop, and acreage to keep it active for this session.',
        'اس سیشن کے لیے کھیت کا نام، فصل اور رقبہ شامل کریں۔',
      ),
    ),
  );

  Widget _fieldCard(FarmField field) {
    final selected = field.id == _selectedFieldId;
    return AppCard(
      color: selected ? AppColors.greenPale : AppColors.surface,
      padding: const EdgeInsets.all(15),
      onTap: () => _selectField(field),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: selected ? AppColors.surface : AppColors.greenPale,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.grass, color: AppColors.greenDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  field.name,
                  style: AppTypography.title.copyWith(
                    color: AppColors.ink,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_cropLabel(field.crop)} · ${field.acreageLabel} ${_text('acres', 'ایکڑ')}',
                  textDirection: TextDirection.ltr,
                  style: AppTypography.bodyCopy.copyWith(
                    color: AppColors.inkSoft,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: _text('Field options', 'کھیت کے اختیارات'),
            onSelected: (value) {
              if (value == 'edit') {
                _editField(field);
              } else {
                _deleteField(field);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'edit', child: Text(_text('Edit', 'ترمیم'))),
              PopupMenuItem(
                value: 'delete',
                child: Text(_text('Delete', 'حذف کریں')),
              ),
            ],
          ),
          Icon(
            selected
                ? Iconsax.tick_circle5
                : (_isUrdu ? Iconsax.arrow_left_2 : Iconsax.arrow_right_3),
            color: selected ? AppColors.greenDark : AppColors.inkSoft,
          ),
        ],
      ),
    );
  }

  String _cropLabel(String crop) => switch (crop) {
    'Wheat' => _text('Wheat', 'گندم'),
    'Cotton' => _text('Cotton', 'کپاس'),
    'Rice' => _text('Rice', 'چاول'),
    'Sugarcane' => _text('Sugarcane', 'گنا'),
    'Maize' => _text('Maize', 'مکئی'),
    _ => crop,
  };
}
