import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:agriwatch/core/design/app_icons.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_components.dart';
import '../../core/design/app_design.dart';
import '../../core/design/app_typography.dart';
import '../alerts/alerts_screen.dart';
import '../complaints/screens/complaints_screen.dart';
import '../profile/models/user_profile.dart';
import 'models/explore_geography.dart';
import 'models/district_labels.dart';
import 'services/explore_geography_service.dart';
import 'services/environmental_repository.dart';
import 'models/environmental_record.dart';
import 'widgets/environmental_panel.dart';

enum ExploreTopic { drought, vegetation, soilMoisture, rainfall }

enum ExploreDetail { overview, history, outlook, weather, alerts }

enum _MonitoringDataKind { observed, historical, predicted, forecast }

class _MonitoringMetricPresentation {
  const _MonitoringMetricPresentation({
    required this.title,
    required this.titleUr,
    required this.icon,
    required this.unit,
    required this.kind,
  });

  final String title;
  final String titleUr;
  final IconData icon;
  final String unit;
  final _MonitoringDataKind kind;
}

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({
    super.key,
    this.profile,
    this.initialDistrictName,
    this.geographyLoader,
    this.initialTopic = ExploreTopic.drought,
    this.initialDetail = ExploreDetail.overview,
    this.environmentalRepository = const UnavailableEnvironmentalRepository(),
  });

  final UserProfile? profile;
  final String? initialDistrictName;
  final Future<ExploreGeography> Function()? geographyLoader;
  final ExploreTopic initialTopic;
  final ExploreDetail initialDetail;
  final EnvironmentalRepository environmentalRepository;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final ExploreGeographyService _service = const ExploreGeographyService();
  final TransformationController _mapTransformation =
      TransformationController();
  late Future<ExploreGeography> _geographyFuture = _loadGeography();
  ExploreBoundary? _selectedDistrict;
  late ExploreTopic _topic = widget.initialTopic;
  late ExploreDetail _detail = widget.initialDetail;
  bool _showDetails = false;

  bool get _isUrdu => AppCopy.isUrdu;

  String _text(String en, String ur) => AppCopy.text(en, ur);

  Future<ExploreGeography> _loadGeography() async {
    final geography = await (widget.geographyLoader?.call() ?? _service.load());
    final requestedName = widget.initialDistrictName?.trim().toLowerCase();
    if (requestedName != null && requestedName.isNotEmpty) {
      final matches = geography.districts.where(
        (district) => district.name.trim().toLowerCase() == requestedName,
      );
      if (matches.isNotEmpty) {
        _selectedDistrict = matches.first;
        _showDetails = true;
        _detail = widget.initialDetail;
      }
    }
    return geography;
  }

  @override
  void dispose() {
    _mapTransformation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
    child: SafeArea(
      child: FutureBuilder<ExploreGeography>(
        future: _geographyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return _loading();
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return _loadError();
          }
          final geography = snapshot.data!;
          return _showDetails ? _detailPage(geography) : _mapPage(geography);
        },
      ),
    ),
  );

  Widget _loading() => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.green),
          const SizedBox(height: 16),
          Text(
            _text(
              'Loading the geographic reference…',
              'جغرافیائی نقشہ لوڈ ہو رہا ہے…',
            ),
            textAlign: TextAlign.center,
            style: _isUrdu ? AppTypography.urdu : AppTypography.bodyCopy,
          ),
        ],
      ),
    ),
  );

  Widget _loadError() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: EmptyState(
        icon: Iconsax.map,
        title: _text('The map could not be loaded.', 'نقشہ لوڈ نہیں ہو سکا۔'),
        message: _text(
          'The local boundary reference is unavailable. Retry to load it again.',
          'مقامی حدود کا نقشہ دستیاب نہیں۔ اسے دوبارہ لوڈ کرنے کی کوشش کریں۔',
        ),
        action: FilledButton.icon(
          onPressed: () => setState(() => _geographyFuture = _loadGeography()),
          icon: const Icon(Iconsax.refresh),
          label: Text(_text('Retry', 'دوبارہ کوشش کریں')),
        ),
      ),
    ),
  );

  Widget _mapPage(ExploreGeography geography) => ListView(
    padding: AppDesign.pagePadding.copyWith(top: 14, bottom: 28),
    children: [
      _header(),
      const SizedBox(height: 23),
      Text(
        _text(
          'SEE THE LAND. UNDERSTAND THE SIGNS.',
          'زمین دیکھیں۔ علامات سمجھیں۔',
        ),
        style: AppTypography.eyebrow.copyWith(
          color: AppColors.green,
          letterSpacing: _isUrdu ? 0 : 1.3,
          fontFamily: _isUrdu
              ? AppTypography.urduFamily
              : AppTypography.bodyFamily,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        _text('Explore Pakistan', 'پاکستان دریافت کریں'),
        style: (_isUrdu ? AppTypography.urduHeroTitle : AppTypography.heroTitle)
            .copyWith(color: AppColors.ink),
      ),
      const SizedBox(height: 14),
      _searchButton(),
      const SizedBox(height: 14),
      _topicSelector(),
      const SizedBox(height: 14),
      _mapCard(geography),
      const SizedBox(height: 14),
      _legend(),
      if (_selectedDistrict != null) ...[
        const SizedBox(height: 16),
        _districtPreview(_selectedDistrict!),
      ],
      const SizedBox(height: 18),
      _boundaryNote(geography),
    ],
  );

  Widget _header() => Row(
    children: [
      Image.asset('assets/images/Agriwatch logo.png', width: 34, height: 34),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          'AgriWatch',
          textDirection: TextDirection.ltr,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFamily: AppTypography.displayFamily,
            color: AppColors.greenDark,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      IconButton.filledTonal(
        tooltip: _text('About this map', 'نقشے کے بارے میں'),
        onPressed: () => _showAbout(context, _geographyFuture),
        icon: const Icon(Iconsax.info_circle),
        style: IconButton.styleFrom(
          foregroundColor: AppColors.greenDark,
          backgroundColor: AppColors.greenPale,
          minimumSize: const Size(44, 44),
        ),
      ),
    ],
  );

  Widget _searchButton() => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: _openSearch,
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Iconsax.search_normal_1, color: AppColors.inkSoft),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  _text('Find a district', 'ضلع تلاش کریں'),
                  style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                      .copyWith(color: AppColors.inkSoft),
                ),
              ),
              Text(
                _text('PAKISTAN', 'پاکستان'),
                textDirection: TextDirection.ltr,
                style: AppTypography.eyebrow.copyWith(
                  color: AppColors.inkSoft,
                  fontSize: 8,
                  letterSpacing: _isUrdu ? 0 : 1,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _topicSelector() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final topic in ExploreTopic.values) ...[
          _topicChip(topic),
          if (topic != ExploreTopic.values.last) const SizedBox(width: 7),
        ],
      ],
    ),
  );

  Widget _topicChip(ExploreTopic topic) {
    final selected = _topic == topic;
    return Semantics(
      button: true,
      selected: selected,
      child: ChoiceChip(
        selected: selected,
        onSelected: (_) => setState(() => _topic = topic),
        avatar: Icon(_topicIcon(topic), size: 16),
        label: Text(_topicName(topic)),
        labelStyle: TextStyle(
          color: selected ? AppColors.greenDark : AppColors.inkSoft,
          fontSize: _isUrdu ? 12 : 11,
          fontFamily: _isUrdu
              ? AppTypography.urduFamily
              : AppTypography.bodyFamily,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
        selectedColor: AppColors.greenPale,
        backgroundColor: AppColors.surface,
        side: BorderSide(color: selected ? AppColors.green : AppColors.line),
        showCheckmark: false,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  Widget _mapCard(ExploreGeography geography) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: const Color(0xFFF1F4EA),
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 9),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _text('Pakistan district map', 'پاکستان کے اضلاع کا نقشہ'),
                  style: AppTypography.fieldLabel.copyWith(
                    color: AppColors.ink,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                _text(
                  'BOUNDARIES · ${geography.boundaryYear}',
                  'حدود · ${geography.boundaryYear}',
                ),
                textDirection: TextDirection.ltr,
                style: AppTypography.eyebrow.copyWith(
                  color: AppColors.inkSoft,
                  fontSize: 7,
                  letterSpacing: _isUrdu ? 0 : .7,
                ),
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final height = math.min(410.0, constraints.maxWidth * 1.12);
            return SizedBox(
              width: constraints.maxWidth,
              height: height,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: InteractiveViewer(
                      transformationController: _mapTransformation,
                      minScale: 1,
                      maxScale: 4,
                      boundaryMargin: const EdgeInsets.all(80),
                      child: SizedBox.expand(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (details) {
                            final painter = PakistanBoundaryPainter(
                              geography: geography,
                              selectedId: _selectedDistrict?.id,
                            );
                            final tapped = painter.districtAt(
                              details.localPosition,
                              Size(constraints.maxWidth, height),
                            );
                            if (tapped != null) _selectDistrict(tapped);
                          },
                          child: CustomPaint(
                            painter: PakistanBoundaryPainter(
                              geography: geography,
                              selectedId: _selectedDistrict?.id,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(end: 9, top: 10, child: _mapControls()),
                  PositionedDirectional(
                    start: 14,
                    top: 14,
                    child: Semantics(
                      label: _text('North', 'شمال'),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.navigation_outlined,
                            size: 20,
                            color: AppColors.inkSoft,
                          ),
                          Text(
                            _text('N', 'شمال'),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(13, 6, 13, 12),
          child: Row(
            children: [
              const Icon(
                Icons.touch_app_outlined,
                size: 15,
                color: AppColors.inkSoft,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _text(
                    'Select a district · pinch or use controls to zoom',
                    'ضلع منتخب کریں · زوم کے لیے پنچ یا کنٹرول استعمال کریں',
                  ),
                  style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                      .copyWith(color: AppColors.inkSoft, fontSize: 10),
                ),
              ),
              IconButton(
                tooltip: _text('Reset map', 'نقشہ ری سیٹ کریں'),
                onPressed: _resetMap,
                icon: const Icon(Iconsax.refresh, size: 17),
                color: AppColors.inkSoft,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _mapControls() => Material(
    color: AppColors.surface.withValues(alpha: .96),
    borderRadius: BorderRadius.circular(13),
    elevation: 1,
    child: Column(
      children: [
        IconButton(
          tooltip: _text('Zoom in', 'بڑا کریں'),
          onPressed: () => _zoomMap(1.25),
          icon: const Icon(Iconsax.add, size: 18),
          visualDensity: VisualDensity.compact,
        ),
        const SizedBox(
          width: 25,
          child: Divider(height: 1, color: AppColors.line),
        ),
        IconButton(
          tooltip: _text('Zoom out', 'چھوٹا کریں'),
          onPressed: () => _zoomMap(.8),
          icon: const Icon(Iconsax.minus, size: 18),
          visualDensity: VisualDensity.compact,
        ),
      ],
    ),
  );

  void _zoomMap(double factor) {
    final current = _mapTransformation.value.getMaxScaleOnAxis();
    final next = (current * factor).clamp(1.0, 4.0);
    _mapTransformation.value = _mapTransformation.value.clone()
      ..scaleByDouble(next / current, next / current, 1, 1);
  }

  void _resetMap() {
    _mapTransformation.value = Matrix4.identity();
    setState(() {
      _selectedDistrict = null;
      _showDetails = false;
    });
  }

  Widget _legend() => AppCard(
    padding: const EdgeInsets.all(15),
    color: AppColors.surface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_topic == ExploreTopic.drought) ...[
          Text(
            _text(
              'Drought scale · no current classification',
              'خشک سالی کا پیمانہ · موجودہ درجہ بندی دستیاب نہیں',
            ),
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final item in [
                (AppColors.droughtNormal, _text('Normal', 'معمول')),
                (AppColors.droughtModerate, _text('Moderate', 'درمیانی')),
                (AppColors.droughtSevere, _text('Severe', 'شدید')),
                (AppColors.droughtExtreme, _text('Extreme', 'انتہائی شدید')),
              ])
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 12, height: 12, color: item.$1),
                    const SizedBox(width: 5),
                    Text(item.$2, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Icon(_topicIcon(_topic), color: AppColors.green, size: 17),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _topicName(_topic),
                style: AppTypography.fieldLabel.copyWith(
                  color: AppColors.ink,
                  fontSize: 13,
                ),
              ),
            ),
            _unavailableBadge(),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          _topicUnavailable(_topic),
          style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
              .copyWith(color: AppColors.inkSoft),
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F3E2),
                border: Border.all(color: AppColors.green),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _text('Selected district boundary', 'منتخب ضلع کی حد'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
              ),
            ),
            Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAF4),
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              _text('No live reading', 'براہ راست پیمائش نہیں'),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _unavailableBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.clayPale,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      _text('UNAVAILABLE', 'دستیاب نہیں'),
      style: AppTypography.eyebrow.copyWith(
        color: AppColors.clay,
        fontSize: _isUrdu ? 8 : 7,
        letterSpacing: _isUrdu ? 0 : .6,
      ),
    ),
  );

  Widget _districtPreview(ExploreBoundary district) => AppCard(
    padding: const EdgeInsets.all(16),
    color: const Color(0xFFF0F5EA),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Iconsax.location, color: AppColors.greenDark),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    district.name,
                    textDirection: TextDirection.ltr,
                    style: AppTypography.title.copyWith(
                      fontSize: 19,
                      color: AppColors.ink,
                    ),
                  ),
                  if (district.province != null)
                    Text(
                      _provinceName(district.province!),
                      style:
                          (_isUrdu
                                  ? AppTypography.urdu
                                  : AppTypography.bodyCopy)
                              .copyWith(color: AppColors.inkSoft),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Text(
          _text(
            'Monitoring readings are not available for this district.',
            'اس ضلع کے لیے نگرانی کی پیمائش دستیاب نہیں۔',
          ),
          style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
              .copyWith(color: AppColors.inkSoft),
        ),
        const SizedBox(height: 12),
        AppButton(
          label: _text('View district information', 'ضلعی معلومات دیکھیں'),
          onPressed: () => setState(() {
            _showDetails = true;
            _detail = ExploreDetail.overview;
          }),
          icon: Icon(_isUrdu ? Iconsax.arrow_left_2 : Iconsax.arrow_right_3),
        ),
      ],
    ),
  );

  Widget _boundaryNote(ExploreGeography geography) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Iconsax.info_circle, color: AppColors.inkSoft, size: 15),
      const SizedBox(width: 7),
      Expanded(
        child: Text(
          _text(
            'Map boundaries are a historical geographic reference. They may not match current administrative divisions. No drought or weather measurements are shown.',
            'نقشے کی حدود تاریخی جغرافیائی حوالہ ہیں اور موجودہ انتظامی تقسیم سے مختلف ہو سکتی ہیں۔ خشک سالی یا موسم کی پیمائش نہیں دکھائی گئی۔',
          ),
          style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
              .copyWith(color: AppColors.inkSoft, fontSize: 10),
        ),
      ),
    ],
  );

  Widget _detailPage(ExploreGeography geography) {
    final district = _selectedDistrict;
    if (district == null) {
      return _mapPage(geography);
    }
    return ListView(
      padding: AppDesign.pagePadding.copyWith(top: 14, bottom: 30),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: _text('Back to map', 'نقشے پر واپس'),
              onPressed: () => setState(() => _showDetails = false),
              icon: Icon(
                _isUrdu ? Iconsax.arrow_right_3 : Iconsax.arrow_left_2,
                color: AppColors.ink,
              ),
            ),
            Expanded(
              child: Text(
                _text('DISTRICT INFORMATION', 'ضلعی معلومات'),
                textAlign: TextAlign.center,
                style: AppTypography.eyebrow.copyWith(
                  color: AppColors.inkSoft,
                  letterSpacing: _isUrdu ? 0 : 1.2,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
        const SizedBox(height: 17),
        Text(
          district.name,
          textDirection: TextDirection.ltr,
          style: AppTypography.heroTitle.copyWith(
            color: AppColors.greenDark,
            fontSize: 31,
          ),
        ),
        if (district.province != null) ...[
          const SizedBox(height: 5),
          Text(
            _provinceName(district.province!),
            style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                .copyWith(color: AppColors.inkSoft),
          ),
        ],
        const SizedBox(height: 21),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final detail in ExploreDetail.values) ...[
                _detailChip(detail),
                const SizedBox(width: 7),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        _detailContent(geography, district),
        const SizedBox(height: 18),
        _boundaryNote(geography),
      ],
    );
  }

  Widget _detailChip(ExploreDetail detail) {
    final active = _detail == detail;
    return ChoiceChip(
      selected: active,
      onSelected: (_) => setState(() => _detail = detail),
      label: Text(_detailName(detail)),
      labelStyle: TextStyle(
        color: active ? AppColors.greenDark : AppColors.inkSoft,
        fontSize: _isUrdu ? 11 : 10,
        fontFamily: _isUrdu
            ? AppTypography.urduFamily
            : AppTypography.bodyFamily,
        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
      ),
      selectedColor: AppColors.greenPale,
      backgroundColor: AppColors.surface,
      side: BorderSide(color: active ? AppColors.green : AppColors.line),
      showCheckmark: false,
    );
  }

  Widget _detailContent(ExploreGeography geography, ExploreBoundary district) {
    final topic = switch (_detail) {
      ExploreDetail.overview => _text('District overview', 'ضلع کا جائزہ'),
      ExploreDetail.history => _text(
        'Historical observations',
        'تاریخی مشاہدات',
      ),
      ExploreDetail.outlook => _text('Drought outlook', 'خشک سالی کی پیش گوئی'),
      ExploreDetail.weather => _text('Weather', 'موسم'),
      ExploreDetail.alerts => _text('Local alerts', 'مقامی انتباہات'),
    };
    final message = switch (_detail) {
      ExploreDetail.overview => _text(
        'Drought, vegetation, soil-moisture, and rainfall readings are not connected to this mobile app.',
        'خشک سالی، سبزے، مٹی کی نمی اور بارش کی پیمائش اس موبائل ایپ سے منسلک نہیں۔',
      ),
      ExploreDetail.history => _text(
        'No historical monitoring records are available in this app.',
        'اس ایپ میں نگرانی کا تاریخی ریکارڈ دستیاب نہیں۔',
      ),
      ExploreDetail.outlook => _text(
        'A district drought forecast is not available. No risk level has been estimated.',
        'ضلعی خشک سالی کی پیش گوئی دستیاب نہیں۔ خطرے کی سطح کا تخمینہ نہیں لگایا گیا۔',
      ),
      ExploreDetail.weather => _text(
        'Weather observations and forecasts are not connected.',
        'موسم کے مشاہدات اور پیش گوئیاں منسلک نہیں۔',
      ),
      ExploreDetail.alerts => _text(
        'Live local alerts are not available in the mobile app.',
        'موبائل ایپ میں براہ راست مقامی انتباہات دستیاب نہیں۔',
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EnvironmentalPanel(
          repository: widget.environmentalRepository,
          location: GeographicIdentity(
            id: district.id,
            level: GeographicLevel.district,
            catalogVersion: 'geoboundaries-pak-2019-mobile-v1',
          ),
          mode: _detail.name,
          unavailable: switch (_detail) {
            ExploreDetail.overview => _droughtOverview(),
            ExploreDetail.history => _historyPanel(),
            ExploreDetail.outlook => _outlookPanel(),
            ExploreDetail.weather => _weatherPanel(),
            ExploreDetail.alerts => _unavailableCard(
              topic: topic,
              message: message,
            ),
          },
        ),
        if (_detail == ExploreDetail.overview) ...[
          const SizedBox(height: 13),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _text('Geographic reference', 'جغرافیائی حوالہ'),
                  style: AppTypography.fieldLabel.copyWith(
                    color: AppColors.ink,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  _text(
                    'Boundary source: ${geography.source}. Boundary year: ${geography.boundaryYear}.',
                    'حدود کا ماخذ: ${geography.source}۔ حدود کا سال: ${geography.boundaryYear}۔',
                  ),
                  textDirection: TextDirection.ltr,
                  style: AppTypography.bodyCopy.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_detail == ExploreDetail.alerts) ...[
          const SizedBox(height: 12),
          AppButton(
            label: _text('Open alerts', 'انتباہات کھولیں'),
            icon: const Icon(Iconsax.notification),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const AlertsScreen(standalone: true),
              ),
            ),
          ),
        ],
        if (_detail != ExploreDetail.alerts) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => setState(() => _showDetails = false),
            icon: const Icon(Iconsax.map),
            label: Text(_text('Back to map', 'نقشے پر واپس')),
          ),
        ],
        if (widget.profile?.role == 'farmer') ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ComplaintsScreen(profile: widget.profile),
              ),
            ),
            icon: const Icon(Iconsax.note_add),
            label: Text(
              _text('Submit a drought report', 'خشک سالی کی رپورٹ جمع کریں'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _weatherPanel() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _monitoringHeading(
        icon: Icons.cloud_outlined,
        title: _text('District weather', 'ضلع کا موسم'),
        kind: _MonitoringDataKind.forecast,
        subtitle: _text(
          'Weather observations and daily forecasts for the selected district.',
          'منتخب ضلع کے موسمی مشاہدات اور روزانہ کی پیش گوئیاں۔',
        ),
      ),
      const SizedBox(height: 14),
      _monitoringEmptyState(
        icon: Icons.cloud_off_outlined,
        title: _text('Forecast unavailable', 'موسم کی پیش گوئی دستیاب نہیں'),
        message: _text(
          'No forecast has been provided for this district. Weather from another location is not shown as a substitute.',
          'اس ضلع کے لیے کوئی پیش گوئی موجود نہیں۔ کسی دوسرے مقام کا موسم متبادل کے طور پر نہیں دکھایا جا رہا۔',
        ),
      ),
      const SizedBox(height: 18),
      AppSectionHeader(title: _text('Daily forecast', 'روزانہ کی پیش گوئی')),
      const SizedBox(height: 9),
      _metricGrid(const [
        _MonitoringMetricPresentation(
          title: 'Temperature',
          titleUr: 'درجہ حرارت',
          icon: Icons.thermostat_outlined,
          unit: '°C',
          kind: _MonitoringDataKind.forecast,
        ),
        _MonitoringMetricPresentation(
          title: 'Rainfall',
          titleUr: 'بارش',
          icon: Icons.water_drop_outlined,
          unit: 'mm',
          kind: _MonitoringDataKind.forecast,
        ),
        _MonitoringMetricPresentation(
          title: 'Humidity',
          titleUr: 'نمی',
          icon: Icons.opacity,
          unit: '%',
          kind: _MonitoringDataKind.forecast,
        ),
        _MonitoringMetricPresentation(
          title: 'Wind',
          titleUr: 'ہوا',
          icon: Icons.air,
          unit: 'km/h',
          kind: _MonitoringDataKind.forecast,
        ),
      ]),
    ],
  );

  Widget _droughtOverview() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _monitoringHeading(
        icon: Icons.query_stats,
        title: _text('Drought monitoring', 'خشک سالی کی نگرانی'),
        kind: _MonitoringDataKind.observed,
        subtitle: _text(
          'District-level environmental indicators. These are regional measures, not readings from an individual field.',
          'ضلع کی سطح کے ماحولیاتی اشاریے۔ یہ علاقائی پیمائشیں ہیں، کسی انفرادی کھیت کی نہیں۔',
        ),
      ),
      const SizedBox(height: 14),
      _monitoringEmptyState(
        icon: Icons.insights_outlined,
        title: _text('Observations unavailable', 'مشاہدات دستیاب نہیں'),
        message: _text(
          'No current monitoring observations or drought classification are available for this district.',
          'اس ضلع کے لیے موجودہ نگرانی کے مشاہدات یا خشک سالی کی درجہ بندی دستیاب نہیں۔',
        ),
      ),
      const SizedBox(height: 18),
      AppSectionHeader(
        title: _text('Environmental indicators', 'ماحولیاتی اشاریے'),
      ),
      const SizedBox(height: 9),
      _metricGrid(const [
        _MonitoringMetricPresentation(
          title: 'Vegetation (NDVI)',
          titleUr: 'نباتات (این ڈی وی آئی)',
          icon: Icons.grass,
          unit: '',
          kind: _MonitoringDataKind.observed,
        ),
        _MonitoringMetricPresentation(
          title: 'Soil moisture',
          titleUr: 'مٹی کی نمی',
          icon: Icons.water_drop_outlined,
          unit: '%',
          kind: _MonitoringDataKind.observed,
        ),
        _MonitoringMetricPresentation(
          title: 'Recent rainfall',
          titleUr: 'حالیہ بارش',
          icon: Icons.cloud_outlined,
          unit: 'mm',
          kind: _MonitoringDataKind.observed,
        ),
      ]),
    ],
  );

  Widget _historyPanel() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _monitoringHeading(
        icon: Icons.history,
        title: _text('Historical monitoring', 'تاریخی نگرانی'),
        kind: _MonitoringDataKind.historical,
        subtitle: _text(
          'Past environmental records are shown separately from current observations and future outlooks.',
          'ماضی کے ماحولیاتی ریکارڈ موجودہ مشاہدات اور آئندہ جائزے سے الگ رکھے جاتے ہیں۔',
        ),
      ),
      const SizedBox(height: 14),
      _monitoringEmptyState(
        icon: Icons.calendar_month_outlined,
        title: _text('No history available', 'تاریخی ریکارڈ دستیاب نہیں'),
        message: _text(
          'Historical records and trend charts have not been provided for this district.',
          'اس ضلع کے لیے تاریخی ریکارڈ اور رجحان کے چارٹ فراہم نہیں کیے گئے۔',
        ),
      ),
    ],
  );

  Widget _outlookPanel() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _monitoringHeading(
        icon: Icons.trending_up,
        title: _text('Drought outlook', 'خشک سالی کا آئندہ جائزہ'),
        kind: _MonitoringDataKind.predicted,
        subtitle: _text(
          'Model predictions are presented separately from measured environmental conditions.',
          'ماڈل کی پیش گوئیاں ماحولیاتی پیمائشوں سے الگ دکھائی جاتی ہیں۔',
        ),
      ),
      const SizedBox(height: 14),
      _monitoringEmptyState(
        icon: Icons.insights_outlined,
        title: _text('Outlook unavailable', 'آئندہ جائزہ دستیاب نہیں'),
        message: _text(
          'No model outlook has been provided for this district. No drought risk or severity is estimated here.',
          'اس ضلع کے لیے ماڈل کا کوئی جائزہ موجود نہیں۔ یہاں خشک سالی کے خطرے یا شدت کا اندازہ نہیں لگایا گیا۔',
        ),
      ),
    ],
  );

  Widget _monitoringEmptyState({
    required IconData icon,
    required String title,
    required String message,
  }) => AppCard(
    color: const Color(0xFFF1F4EA),
    padding: const EdgeInsets.all(15),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            color: AppColors.greenPale,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.green, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                textAlign: TextAlign.start,
                style:
                    (_isUrdu
                            ? AppTypography.urdu.copyWith(
                                fontWeight: FontWeight.w700,
                                height: 1.9,
                              )
                            : AppTypography.fieldLabel.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ))
                        .copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: 5),
              Text(
                message,
                textAlign: TextAlign.start,
                style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                    .copyWith(color: AppColors.inkSoft),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _monitoringHeading({
    required IconData icon,
    required String title,
    required _MonitoringDataKind kind,
    required String subtitle,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, color: AppColors.green, size: 19),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _dataKindBadge(kind),
        ],
      ),
      const SizedBox(height: 7),
      Text(
        subtitle,
        style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy).copyWith(
          color: AppColors.inkSoft,
        ),
      ),
    ],
  );

  Widget _metricGrid(List<_MonitoringMetricPresentation> metrics) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.maxWidth - 10) / 2;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final metric in metrics)
                SizedBox(width: width, child: _metricCard(metric)),
            ],
          );
        },
      );

  Widget _metricCard(_MonitoringMetricPresentation metric) => AppCard(
    padding: const EdgeInsets.all(13),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(metric.icon, color: AppColors.green, size: 17),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                _text(metric.title, metric.titleUr),
                style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                    .copyWith(color: AppColors.inkSoft, fontSize: 11),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '—',
              style: AppTypography.title.copyWith(
                color: AppColors.ink,
                fontSize: 23,
              ),
            ),
            if (metric.unit.isNotEmpty) ...[
              const SizedBox(width: 4),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  metric.unit,
                  textDirection: TextDirection.ltr,
                  style: AppTypography.fieldLabel.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
            ],
          ],
        ),
        Text(
          _dataKindName(metric.kind),
          style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
              .copyWith(color: AppColors.inkSoft, fontSize: 10),
        ),
      ],
    ),
  );

  Widget _dataKindBadge(_MonitoringDataKind kind) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.greenPale,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      _dataKindName(kind),
      style: (_isUrdu ? AppTypography.urduFieldLabel : AppTypography.fieldLabel)
          .copyWith(color: AppColors.greenDark, fontSize: 10),
    ),
  );

  String _dataKindName(_MonitoringDataKind kind) => switch (kind) {
    _MonitoringDataKind.observed => _text('Observed', 'مشاہدہ'),
    _MonitoringDataKind.historical => _text('Historical', 'تاریخی'),
    _MonitoringDataKind.predicted => _text('Prediction', 'پیش گوئی'),
    _MonitoringDataKind.forecast => _text('Forecast', 'موسمی پیش گوئی'),
  };

  Widget _unavailableCard({required String topic, required String message}) =>
      Container(
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F4EA),
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    topic,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _unavailableBadge(),
              ],
            ),
            const SizedBox(height: 13),
            Text(
              message,
              style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                  .copyWith(color: AppColors.inkSoft),
            ),
          ],
        ),
      );

  Future<void> _openSearch() async {
    final geography = await _geographyFuture;
    if (!mounted) return;
    final selected = await showModalBottomSheet<ExploreBoundary>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _DistrictSearchSheet(
        geography: geography,
        isUrdu: _isUrdu,
        initialDistrict: widget.profile?.district,
      ),
    );
    if (selected != null && mounted) _selectDistrict(selected);
  }

  void _selectDistrict(ExploreBoundary district) {
    setState(() {
      _selectedDistrict = district;
      _showDetails = false;
    });
  }

  void _showAbout(BuildContext context, Future<ExploreGeography> geography) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => FutureBuilder<ExploreGeography>(
        future: geography,
        builder: (context, snapshot) {
          final data = snapshot.data;
          return Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _text('About this map', 'اس نقشے کے بارے میں'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  _text(
                    data == null
                        ? 'This screen contains administrative boundaries only. Live drought and weather data are not connected.'
                        : 'This map uses ${data.source} administrative boundaries from ${data.boundaryYear}. The reference is public domain and is not an assertion of current official boundaries. Monitoring readings are not included.',
                    data == null
                        ? 'اس نقشے میں صرف انتظامی حدود ہیں۔ خشک سالی اور موسم کی براہ راست معلومات منسلک نہیں۔'
                        : 'یہ نقشہ ${data.boundaryYear} کی ${data.source} انتظامی حدود استعمال کرتا ہے۔ یہ عوامی ملکیت کا حوالہ ہے، موجودہ سرکاری حدود کی تصدیق نہیں۔ نگرانی کی پیمائش شامل نہیں۔',
                  ),
                  style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                      .copyWith(color: AppColors.inkSoft),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String _topicName(ExploreTopic topic) => switch (topic) {
    ExploreTopic.drought => _text('Drought', 'خشک سالی'),
    ExploreTopic.vegetation => _text('Vegetation', 'سبزہ'),
    ExploreTopic.soilMoisture => _text('Soil moisture', 'مٹی کی نمی'),
    ExploreTopic.rainfall => _text('Rainfall', 'بارش'),
  };

  IconData _topicIcon(ExploreTopic topic) => switch (topic) {
    ExploreTopic.drought => Iconsax.sun_1,
    ExploreTopic.vegetation => Iconsax.tree,
    ExploreTopic.soilMoisture => Iconsax.drop,
    ExploreTopic.rainfall => Iconsax.cloud,
  };

  String _topicUnavailable(ExploreTopic topic) => switch (topic) {
    ExploreTopic.drought => _text(
      'District drought monitoring is not connected. No severity is inferred from boundaries.',
      'ضلعی خشک سالی کی نگرانی منسلک نہیں۔ حدود سے شدت کا اندازہ نہیں لگایا گیا۔',
    ),
    ExploreTopic.vegetation => _text(
      'Satellite vegetation readings are not available in this app.',
      'اس ایپ میں سیٹلائٹ سبزے کی پیمائش دستیاب نہیں۔',
    ),
    ExploreTopic.soilMoisture => _text(
      'Soil-moisture readings are not available in this app.',
      'اس ایپ میں مٹی کی نمی کی پیمائش دستیاب نہیں۔',
    ),
    ExploreTopic.rainfall => _text(
      'District rainfall observations are not available in this app.',
      'اس ایپ میں ضلعی بارش کے مشاہدات دستیاب نہیں۔',
    ),
  };

  String _detailName(ExploreDetail detail) => switch (detail) {
    ExploreDetail.overview => _text('Overview', 'جائزہ'),
    ExploreDetail.history => _text('History', 'تاریخ'),
    ExploreDetail.outlook => _text('Outlook', 'پیش گوئی'),
    ExploreDetail.weather => _text('Weather', 'موسم'),
    ExploreDetail.alerts => _text('Alerts', 'انتباہات'),
  };

  String _provinceName(String name) {
    if (!_isUrdu) return name;
    return switch (name) {
      'Balochistan' => 'بلوچستان',
      'Sindh' => 'سندھ',
      'Punjab' => 'پنجاب',
      'Khyber Pakhtunkhwa' => 'خیبر پختونخوا',
      'Gilgit-Baltistan' => 'گلگت بلتستان',
      'Azad Kashmir' => 'آزاد کشمیر',
      'Islamabad Capital Territory' => 'اسلام آباد کیپیٹل ٹیریٹری',
      _ => name,
    };
  }
}

class _DistrictSearchSheet extends StatefulWidget {
  const _DistrictSearchSheet({
    required this.geography,
    required this.isUrdu,
    required this.initialDistrict,
  });

  final ExploreGeography geography;
  final bool isUrdu;
  final String? initialDistrict;

  @override
  State<_DistrictSearchSheet> createState() => _DistrictSearchSheetState();
}

class _DistrictSearchSheetState extends State<_DistrictSearchSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialDistrict ?? '',
  );
  String _query = '';
  String? _province;

  String _text(String en, String ur) => widget.isUrdu ? ur : en;

  @override
  void initState() {
    super.initState();
    _query = _controller.text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provinces =
        widget.geography.districts
            .map((district) => district.province)
            .whereType<String>()
            .toSet()
            .toList()
          ..sort();
    final query = _query.trim().toLowerCase();
    final results = widget.geography.districts.where((district) {
      final matchesProvince =
          _province == null || district.province == _province;
      final matchesQuery =
          query.isEmpty || districtMatches(district.name, query);
      return matchesProvince && matchesQuery;
    }).toList()..sort((a, b) => a.name.compareTo(b.name));

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .78,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _text('Find a district', 'ضلع تلاش کریں'),
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: AppColors.ink),
                  ),
                ),
                IconButton(
                  tooltip: _text('Close', 'بند کریں'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Iconsax.close_circle),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              autofocus: true,
              textDirection: TextDirection.ltr,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                prefixIcon: const Icon(Iconsax.search_normal_1),
                hintText: _text(
                  'Search by district name',
                  'ضلع کے نام سے تلاش کریں',
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: _text('Clear search', 'تلاش صاف کریں'),
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Iconsax.close_circle),
                      ),
              ),
            ),
            const SizedBox(height: 11),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _provinceChip(null, _text('All areas', 'تمام علاقے')),
                  for (final province in provinces)
                    _provinceChip(province, _provinceLabel(province)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: Text(
                        _text(
                          'No districts match your search.',
                          'تلاش سے کوئی ضلع نہیں ملا۔',
                        ),
                        textAlign: TextAlign.center,
                        style:
                            (widget.isUrdu
                                    ? AppTypography.urdu
                                    : AppTypography.bodyCopy)
                                .copyWith(color: AppColors.inkSoft),
                      ),
                    )
                  : ListView.separated(
                      itemCount: results.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, color: AppColors.line),
                      itemBuilder: (context, index) {
                        final district = results[index];
                        return ListTile(
                          minVerticalPadding: 10,
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.greenPale,
                            child: Icon(
                              Iconsax.location,
                              color: AppColors.greenDark,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            district.name,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: district.province == null
                              ? null
                              : Text(_provinceLabel(district.province!)),
                          trailing: Icon(
                            widget.isUrdu
                                ? Iconsax.arrow_left_2
                                : Iconsax.arrow_right_3,
                            size: 18,
                            color: AppColors.inkSoft,
                          ),
                          onTap: () => Navigator.pop(context, district),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _provinceChip(String? value, String label) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 7),
    child: ChoiceChip(
      selected: _province == value,
      onSelected: (_) => setState(() => _province = value),
      label: Text(label),
      labelStyle: TextStyle(
        color: _province == value ? AppColors.greenDark : AppColors.inkSoft,
        fontSize: 10,
        fontFamily: widget.isUrdu
            ? AppTypography.urduFamily
            : AppTypography.bodyFamily,
      ),
      selectedColor: AppColors.greenPale,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: _province == value ? AppColors.green : AppColors.line,
      ),
      showCheckmark: false,
    ),
  );

  String _provinceLabel(String province) {
    if (!widget.isUrdu) return province;
    return switch (province) {
      'Balochistan' => 'بلوچستان',
      'Sindh' => 'سندھ',
      'Punjab' => 'پنجاب',
      'Khyber Pakhtunkhwa' => 'خیبر پختونخوا',
      'Gilgit-Baltistan' => 'گلگت بلتستان',
      'Azad Kashmir' => 'آزاد کشمیر',
      'Islamabad Capital Territory' => 'اسلام آباد',
      _ => province,
    };
  }
}

class PakistanBoundaryPainter extends CustomPainter {
  const PakistanBoundaryPainter({
    required this.geography,
    required this.selectedId,
  });

  final ExploreGeography geography;
  final String? selectedId;

  static const _mapSize = Size(500, 570);

  double _scaleFor(Size size) =>
      math.min(size.width / _mapSize.width, size.height / _mapSize.height);

  Offset _offsetFor(Size size, double scale) => Offset(
    (size.width - _mapSize.width * scale) / 2,
    (size.height - _mapSize.height * scale) / 2,
  );

  ExploreBoundary? districtAt(Offset position, Size size) {
    final scale = _scaleFor(size);
    final mapPoint = (position - _offsetFor(size, scale)) / scale;
    for (final district in geography.districts.reversed) {
      if (district.bounds.contains(mapPoint) &&
          district.path.contains(mapPoint)) {
        return district;
      }
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = _scaleFor(size);
    final offset = _offsetFor(size, scale);
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(scale, scale);

    final provinceFill = Paint()
      ..color = const Color(0xFFF2F2ED)
      ..style = PaintingStyle.fill;
    final provinceStroke = Paint()
      ..color = const Color(0xFFBFCDB7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final province in geography.provinces) {
      canvas.drawPath(province.path, provinceFill);
      canvas.drawPath(province.path, provinceStroke);
    }

    final districtFill = Paint()..style = PaintingStyle.fill;
    final districtStroke = Paint()
      ..color = const Color(0xFFA9B1A4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .62;
    for (final district in geography.districts) {
      districtFill.color = district.id == selectedId
          ? const Color(0xFFD6E9CA)
          : const Color(0xFFF8FAF4);
      canvas.drawPath(district.path, districtFill);
      canvas.drawPath(district.path, districtStroke);
    }
    // Hatching means unavailable, never the green Normal drought class.
    final unavailableArea = Path();
    for (final district in geography.districts) {
      unavailableArea.addPath(district.path, Offset.zero);
    }
    canvas.save();
    canvas.clipPath(unavailableArea);
    final hatch = Paint()
      ..color = const Color(0xFFD6DAD2)
      ..strokeWidth = .7;
    for (double x = -570; x < 500; x += 9) {
      canvas.drawLine(Offset(x, 0), Offset(x + 570, 570), hatch);
    }
    canvas.restore();
    if (selectedId != null) {
      final selected = geography.districts
          .where((district) => district.id == selectedId)
          .firstOrNull;
      if (selected != null) {
        canvas.drawPath(
          selected.path,
          Paint()
            ..color = AppColors.green
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.1,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PakistanBoundaryPainter oldDelegate) =>
      oldDelegate.selectedId != selectedId ||
      oldDelegate.geography != geography;
}
