import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../api/irrigation_api.dart';
import '../api/locations.dart';
import '../api/models.dart';
import 'location_picker_screen.dart';
import 'strings.dart';

class FarmFormScreen extends StatefulWidget {
  const FarmFormScreen({
    super.key,
    required this.api,
    required this.language,
    this.farm,
    this.profileDistrict,
  });

  final IrrigationApi api;
  final ValueNotifier<String> language;
  final Farm? farm;

  /// District from the AgriWatch profile, used to place a new farm.
  final String? profileDistrict;

  @override
  State<FarmFormScreen> createState() => _FarmFormScreenState();
}

class _FarmFormScreenState extends State<FarmFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _area = TextEditingController(
    text: (widget.farm?.areaAcres ?? 1).toString(),
  );
  late final _discharge = TextEditingController(
    text: widget.farm?.tubewellDischargeLps?.toString() ?? '',
  );
  late String? _district = widget.farm?.district;
  late double? _lat = widget.farm?.latitude;
  late double? _lon = widget.farm?.longitude;
  late String _crop = widget.farm?.crop ?? 'wheat';
  late String _soil = widget.farm?.soilTexture ?? 'loam';
  late String _source = widget.farm?.waterSource ?? 'tubewell';
  late int _turn = widget.farm?.canalTurnWeekday ?? 3;
  late DateTime _sowing =
      widget.farm?.sowingDate ??
      DateTime.now().subtract(const Duration(days: 30));
  bool _busy = false;
  bool _missingLocation = false;
  String? _error;

  bool get _usesCanal => _source == 'canal' || _source == 'canal_and_tubewell';
  bool get _usesTubewell =>
      _source == 'tubewell' || _source == 'canal_and_tubewell';

  @override
  void initState() {
    super.initState();
    if (widget.farm == null) _placeAtProfileDistrict();
  }

  /// A new farm starts at the centre of the farmer's profile district.
  Future<void> _placeAtProfileDistrict() async {
    try {
      final home = (await DistrictCatalog.load()).byName(
        widget.profileDistrict,
      );
      if (home == null || !mounted || _lat != null) return;
      setState(() {
        _district = home.name;
        _lat = home.latitude;
        _lon = home.longitude;
      });
    } catch (_) {
      // The farmer can still choose the location on the map.
    }
  }

  @override
  void dispose() {
    _area.dispose();
    _discharge.dispose();
    super.dispose();
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.of(context).push<PickedLocation>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(
          language: widget.language,
          initial: _lat == null ? null : LatLng(_lat!, _lon!),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _lat = picked.latitude;
      _lon = picked.longitude;
      _district = picked.district?.name ?? _district;
      _missingLocation = false;
    });
  }

  Future<void> _save() async {
    final locationOk =
        _lat != null && _lon != null && (_district ?? '').length >= 2;
    setState(() => _missingLocation = !locationOk);
    if (!_form.currentState!.validate() || !locationOk) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final profile = <String, dynamic>{
      'district': _district,
      'latitude': _lat,
      'longitude': _lon,
      'crop': _crop,
      'sowing_date': isoDate(_sowing),
      'soil_texture': _soil,
      'water_source': _source,
      'canal_turn_weekday': _usesCanal ? _turn : null,
      'area_acres': double.parse(_area.text.trim()),
      'tubewell_discharge_lps':
          _usesTubewell && _discharge.text.trim().isNotEmpty
          ? double.parse(_discharge.text.trim())
          : null,
      'language': widget.language.value,
    };
    try {
      final farm = await widget.api.saveFarm(profile, id: widget.farm?.id);
      if (mounted) Navigator.of(context).pop(farm);
    } on ApiFailure catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _number(
    String? v,
    S s, {
    double? min,
    double? max,
    bool optional = false,
  }) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return optional ? null : s.t('required');
    final n = double.tryParse(text);
    if (n == null) return s.t('required');
    if ((min != null && n < min) || (max != null && n > max)) {
      return '${min ?? ''} – ${max ?? ''}';
    }
    return null;
  }

  /// Label above the input, so it never sits on the input's border.
  Widget _labeled(String label, Widget field) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        field,
      ],
    ),
  );

  Widget _dropdown<T>(
    String label,
    T value,
    Map<T, String> items,
    ValueChanged<T?> onChanged,
  ) => _labeled(
    label,
    DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      items: [
        for (final e in items.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: onChanged,
    ),
  );

  Widget _section(String title, List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    ),
  );

  Widget _locationTile(S s) {
    final has = _lat != null && _lon != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: OutlinedButton(
        onPressed: _pickLocation,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.all(14),
          alignment: AlignmentDirectional.centerStart,
          side: BorderSide(
            color: _missingLocation
                ? Theme.of(context).colorScheme.error
                : Theme.of(context).colorScheme.outline,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.location_on_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    has ? (_district ?? '') : s.t('choose_location'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (has)
                    Text(
                      '${_lat!.toStringAsFixed(4)}, ${_lon!.toStringAsFixed(4)}',
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(s.t(has ? 'change_on_map' : 'pick_on_map')),
          ],
        ),
      ),
    );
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
            appBar: AppBar(title: Text(s.t('setup_farm'))),
            body: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  _section(s.t('farm_location'), [_locationTile(s)]),
                  _section(s.t('section_crop'), [
                    _dropdown<String>(s.t('crop'), _crop, {
                      for (final c in ['wheat', 'cotton', 'rice', 'sugarcane'])
                        c: s.t(c),
                    }, (v) => setState(() => _crop = v!)),
                    _labeled(
                      s.t('sowing_date'),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          alignment: AlignmentDirectional.centerStart,
                        ),
                        icon: const Icon(Icons.calendar_month),
                        label: Text(
                          isoDate(_sowing),
                          textDirection: TextDirection.ltr,
                        ),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _sowing,
                            firstDate: DateTime.now().subtract(
                              const Duration(days: 500),
                            ),
                            lastDate: DateTime.now().add(
                              const Duration(days: 60),
                            ),
                          );
                          if (picked != null) setState(() => _sowing = picked);
                        },
                      ),
                    ),
                    _labeled(
                      s.t('area_acres'),
                      TextFormField(
                        controller: _area,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (v) => _number(v, s, min: 0.01, max: 1000),
                      ),
                    ),
                  ]),
                  _section(s.t('section_water'), [
                    _dropdown<String>(s.t('soil'), _soil, {
                      for (final c in [
                        'sandy',
                        'sandy_loam',
                        'loam',
                        'silt_loam',
                        'clay',
                      ])
                        c: s.t(c),
                    }, (v) => setState(() => _soil = v!)),
                    _dropdown<String>(s.t('water_source'), _source, {
                      for (final c in [
                        'canal',
                        'tubewell',
                        'canal_and_tubewell',
                        'rainfed',
                      ])
                        c: s.t(c),
                    }, (v) => setState(() => _source = v!)),
                    if (_usesCanal)
                      _dropdown<int>(s.t('canal_turn'), _turn, {
                        for (var i = 0; i < 7; i++) i: s.weekday(i),
                      }, (v) => setState(() => _turn = v ?? _turn)),
                    if (_usesTubewell)
                      _labeled(
                        s.t('discharge'),
                        TextFormField(
                          controller: _discharge,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (v) =>
                              _number(v, s, min: 0.1, max: 200, optional: true),
                        ),
                      ),
                  ]),
                  if (_missingLocation)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        s.t('choose_location'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: _busy
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(s.t('save')),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
