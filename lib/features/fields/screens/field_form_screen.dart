import 'package:flutter/material.dart';
import '../../../core/services/record_id.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_components.dart';
import '../../../core/design/app_design.dart';
import '../../../core/design/unsaved_changes_guard.dart';
import '../../../core/design/app_typography.dart';
import '../models/farm_field.dart';

class FieldFormScreen extends StatefulWidget {
  const FieldFormScreen({
    super.key,
    required this.existingFields,
    this.initialField,
  });

  final List<FarmField> existingFields;
  final FarmField? initialField;

  @override
  State<FieldFormScreen> createState() => _FieldFormScreenState();
}

class _FieldFormScreenState extends State<FieldFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _areaController = TextEditingController();
  String _crop = 'Wheat';

  bool get _isUrdu => AppCopy.isUrdu;

  String _text(String english, String urdu) => AppCopy.text(english, urdu);

  static const _crops = ['Wheat', 'Cotton', 'Rice', 'Sugarcane', 'Maize'];

  @override
  void initState() {
    super.initState();
    final field = widget.initialField;
    if (field != null) {
      _nameController.text = field.name;
      _areaController.text = field.areaAcres == null ? '' : field.acreageLabel;
      _crop = field.crop;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return _text('Enter a field name.', 'کھیت کا نام درج کریں۔');
    }
    if (widget.existingFields.any(
      (field) =>
          field.id != widget.initialField?.id &&
          field.name.trim().toLowerCase() == name.toLowerCase(),
    )) {
      return _text(
        'A field with this name already exists.',
        'اس نام کا کھیت پہلے سے موجود ہے۔',
      );
    }
    return null;
  }

  String? _validateArea(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final area = double.tryParse(value.trim());
    if (area == null || !area.isFinite || area <= 0) {
      return _text(
        'Enter an acreage greater than zero.',
        'صفر سے زیادہ رقبہ درج کریں۔',
      );
    }
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final field = FarmField(
      id: widget.initialField?.id ?? newRecordId(),
      name: _nameController.text.trim(),
      crop: _crop,
      areaAcres: double.tryParse(_areaController.text.trim()),
    );
    Navigator.of(context).pop(field);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
    child: UnsavedChangesGuard(
      hasChanges: () =>
          _nameController.text != (widget.initialField?.name ?? '') ||
          _areaController.text !=
              (widget.initialField?.areaAcres == null
                  ? ''
                  : widget.initialField!.acreageLabel) ||
          _crop != (widget.initialField?.crop ?? 'Wheat'),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.initialField == null
                ? _text('Add a field', 'کھیت شامل کریں')
                : _text('Edit field', 'کھیت میں ترمیم'),
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: AppDesign.pagePadding.copyWith(top: 14, bottom: 28),
            children: [
              Text(
                _text('FIELD DETAILS', 'کھیت کی تفصیل'),
                style: AppTypography.eyebrow.copyWith(
                  color: AppColors.inkSoft,
                  letterSpacing: _isUrdu ? 0 : 1.2,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                _text('A little about your field', 'اپنے کھیت کے بارے میں'),
                style:
                    (_isUrdu
                            ? AppTypography.urduHeroTitle
                            : AppTypography.title)
                        .copyWith(color: AppColors.greenDark),
              ),
              const SizedBox(height: 19),
              AppTextField(
                controller: _nameController,
                label: _text('Field name', 'کھیت کا نام'),
                hint: _text('e.g. East field', 'مثلاً مشرقی کھیت'),
                validator: _validateName,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 17),
              DropdownButtonFormField<String>(
                initialValue: _crop,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: _text('Crop', 'فصل'),
                  labelStyle: _isUrdu
                      ? AppTypography.urduFieldLabel
                      : AppTypography.fieldLabel,
                ),
                items: [
                  for (final crop in {..._crops, _crop})
                    DropdownMenuItem(
                      value: crop,
                      child: Text(_cropLabel(crop)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _crop = value);
                },
              ),
              const SizedBox(height: 17),
              TextFormField(
                controller: _areaController,
                textDirection: TextDirection.ltr,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                validator: _validateArea,
                style: AppTypography.fieldInput,
                decoration: InputDecoration(
                  labelText: _text(
                    'Area in acres (optional)',
                    'رقبہ، ایکڑ (اختیاری)',
                  ),
                  labelStyle: _isUrdu
                      ? AppTypography.urduFieldLabel
                      : AppTypography.fieldLabel,
                  hintText: _text('e.g. 8.5', 'مثلاً 8.5'),
                  hintStyle: AppTypography.fieldInput.copyWith(
                    color: AppColors.inkSoft,
                  ),
                  suffixText: _text('acres', 'ایکڑ'),
                  suffixStyle: AppTypography.fieldLabel.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
              const SizedBox(height: 23),
              AppButton(
                label: widget.initialField != null
                    ? _text('Save field changes', 'کھیت کی تبدیلیاں محفوظ کریں')
                    : _text('Add field', 'کھیت شامل کریں'),
                onPressed: _save,
                icon: const Icon(Icons.check),
              ),
              const SizedBox(height: 9),
              Text(
                _text(
                  'After accepting, check the account save status on the fields screen.',
                  'منظوری کے بعد کھیتوں کے صفحے پر اکاؤنٹ میں محفوظ ہونے کی حالت دیکھیں۔',
                ),
                textAlign: TextAlign.center,
                style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                    .copyWith(color: AppColors.inkSoft, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  String _cropLabel(String crop) => switch (crop) {
    'Wheat' => _text('Wheat', 'گندم'),
    'Cotton' => _text('Cotton', 'کپاس'),
    'Rice' => _text('Rice', 'چاول'),
    'Sugarcane' => _text('Sugarcane', 'گنا'),
    'Maize' => _text('Maize', 'مکئی'),
    _ => crop,
  };
}
