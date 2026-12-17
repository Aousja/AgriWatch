import 'package:flutter/material.dart';
import 'package:agriwatch/core/design/app_icons.dart';

import '../../core/design/app_design.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_typography.dart';
import '../advisory/advisory_screen.dart';
import '../alerts/alerts_screen.dart';
import '../complaints/complaints_screen.dart';
import '../explore/explore_screen.dart';
import '../fields/models/farm_field.dart';
import '../fields/repositories/farm_workspace_repository.dart';
import '../predictions/predictions_screens.dart';
import '../fields/screens/fields_screen.dart';
import '../irrigation/models/irrigation_event.dart';
import '../irrigation/models/irrigation_routine.dart';
import '../irrigation/screens/irrigation_screen.dart';
import '../../irrigation/irrigation_launcher.dart';
import '../profile/models/user_profile.dart';
import '../profile/screens/profile_edit_screen.dart';

class HomeScreen extends StatefulWidget {
  final UserProfile? profile;
  final VoidCallback? onProfileUpdated;
  final FarmWorkspaceRepository? farmRepository;

  const HomeScreen({
    super.key,
    this.profile,
    this.onProfileUpdated,
    this.farmRepository,
  });

  static String greetingFor(DateTime time) {
    final hour = time.toLocal().hour;
    if (hour >= 5 && hour < 12) {
      return AppCopy.text('Good morning', 'صبح بخیر');
    }
    if (hour >= 12 && hour < 17) {
      return AppCopy.text('Good afternoon', 'سہ پہر بخیر');
    }
    if (hour >= 17 && hour < 21) {
      return AppCopy.text('Good evening', 'شام بخیر');
    }
    return AppCopy.text('Hello', 'السلام علیکم');
  }

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  Future<void> openFields() => _openFields(context);
  Future<void> openIrrigation() => _openIrrigation(context);

  final List<FarmField> _fields = [];
  final Map<String, IrrigationRoutine> _irrigationRoutines = {};
  List<IrrigationEvent> _irrigationEvents = [];
  String? _activeFieldId;
  late final _farmRepository =
      widget.farmRepository ?? FarmWorkspaceRepository.forBuild();
  bool get _farmAvailable =>
      widget.farmRepository != null || FarmWorkspaceRepository.enabled;
  int _farmRevision = 0;
  bool _farmBusy = false;
  bool _farmLoaded = false;
  final ValueNotifier<String?> _farmStatus = ValueNotifier(null);
  String? get _farmMessage => _farmStatus.value;
  set _farmMessage(String? message) => _farmStatus.value = message;
  bool _farmDirty = false;
  FarmWorkspace? _unconfirmedSave;
  int _farmEditVersion = 0;
  int _unconfirmedEditVersion = 0;
  int _farmEpoch = 0;

  @override
  void dispose() {
    _farmStatus.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (_farmAvailable && profile?.role == 'farmer') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadFarm();
      });
    }
  }

  void _farmChanged() {
    _farmEditVersion++;
    _farmDirty = true;
    if (_farmAvailable && _farmLoaded && !_farmBusy) {
      _saveFarm();
    }
  }

  Future<void> _loadFarm() async {
    if (_farmBusy || profile?.role != 'farmer') return;
    final uid = profile?.uid;
    final epoch = _farmEpoch;
    setState(() => _farmBusy = true);
    try {
      final data = await _farmRepository.load();
      if (!mounted || profile?.uid != uid || _farmEpoch != epoch) return;
      setState(() {
        _fields
          ..clear()
          ..addAll(data.fields);
        _irrigationRoutines
          ..clear()
          ..addAll(data.routines);
        _irrigationEvents = data.events;
        _activeFieldId = _fields.firstOrNull?.id;
        _farmRevision = data.revision;
        _farmLoaded = true;
        _farmDirty = false;
        _unconfirmedSave = null;
        _farmMessage = AppCopy.text(
          'Account records loaded. Accepted edits are saved to your account.',
          'اکاؤنٹ کا ریکارڈ لوڈ ہو گیا۔ منظور کردہ تبدیلیاں اکاؤنٹ میں محفوظ ہوں گی۔',
        );
      });
    } catch (_) {
      if (mounted && profile?.uid == uid && _farmEpoch == epoch) {
        setState(
          () => _farmMessage = AppCopy.text(
            'Could not load account records. Your current entries are kept.',
            'اکاؤنٹ کا ریکارڈ لوڈ نہیں ہو سکا۔ موجودہ اندراجات برقرار ہیں۔',
          ),
        );
      }
    } finally {
      if (mounted && profile?.uid == uid && _farmEpoch == epoch) {
        setState(() => _farmBusy = false);
      }
    }
  }

  Future<void> _saveFarm() async {
    if (_farmBusy || !_farmLoaded || profile?.role != 'farmer') return;
    final uid = profile?.uid;
    final epoch = _farmEpoch;
    var saved = false;
    final snapshot =
        _unconfirmedSave ??
        FarmWorkspace(
          revision: _farmRevision,
          fields: List.of(_fields),
          routines: Map.of(_irrigationRoutines),
          events: List.of(_irrigationEvents),
        );
    if (_unconfirmedSave == null) _unconfirmedEditVersion = _farmEditVersion;
    _farmDirty = _farmEditVersion != _unconfirmedEditVersion;
    _unconfirmedSave = snapshot;
    _farmMessage = AppCopy.text(
      'Saving account records…',
      'اکاؤنٹ کا ریکارڈ محفوظ ہو رہا ہے…',
    );
    setState(() => _farmBusy = true);
    try {
      final revision = await _farmRepository.save(snapshot);
      if (!mounted || profile?.uid != uid || _farmEpoch != epoch) return;
      saved = true;
      _unconfirmedSave = null;
      setState(() {
        _farmRevision = revision;
        _farmMessage = AppCopy.text(
          'Field and watering records saved to your account.',
          'کھیت اور آبپاشی کا ریکارڈ اکاؤنٹ میں محفوظ ہو گیا۔',
        );
      });
    } catch (_) {
      if (!mounted || profile?.uid != uid || _farmEpoch != epoch) return;
      _farmDirty = true;
      if (mounted) {
        setState(
          () => _farmMessage = AppCopy.text(
            'Save could not be confirmed. Entries are kept. Reload before retrying if another device changed this workspace.',
            'محفوظ ہونے کی تصدیق نہیں ہو سکی۔ اندراجات برقرار ہیں۔ دوسرے آلے سے تبدیلی ہوئی ہو تو دوبارہ لوڈ کریں۔',
          ),
        );
      }
    } finally {
      if (mounted && profile?.uid == uid && _farmEpoch == epoch) {
        setState(() => _farmBusy = false);
        if (saved && _farmDirty) _saveFarm();
      }
    }
  }

  UserProfile? get profile => widget.profile;
  VoidCallback? get onProfileUpdated => widget.onProfileUpdated;

  FarmField? get _activeField {
    for (final field in _fields) {
      if (field.id == _activeFieldId) return field;
    }
    return null;
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile?.uid != widget.profile?.uid ||
        oldWidget.profile?.role != widget.profile?.role) {
      _farmEpoch++;
      _fields.clear();
      _irrigationRoutines.clear();
      _irrigationEvents = [];
      _activeFieldId = null;
      _farmLoaded = false;
      _farmRevision = 0;
      _farmMessage = null;
      _farmDirty = false;
      _unconfirmedSave = null;
      _farmBusy = false;
      if (_farmAvailable && profile?.role == 'farmer') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _loadFarm();
        });
      }
    }
  }

  Future<void> _openFields(BuildContext context) async {
    if (profile?.role != 'farmer') return;
    final epoch = _farmEpoch;
    bool currentSession() =>
        mounted && epoch == _farmEpoch && profile?.role == 'farmer';
    if (!_farmAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppCopy.text(
              'Account field storage is not configured for this build.',
              'اس ایپ میں اکاؤنٹ کے کھیتوں کا ذخیرہ ابھی منسلک نہیں۔',
            ),
          ),
        ),
      );
      return;
    }
    if (_farmAvailable && !_farmLoaded) {
      await _loadFarm();
      if (!currentSession() || !_farmLoaded || !context.mounted) return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FieldsScreen(
          storageStatus: _farmStatus,
          initialFields: List.unmodifiable(_fields),
          initialSelectedFieldId: _activeFieldId,
          onFieldSelected: (fieldId) {
            if (!currentSession()) return;
            setState(() => _activeFieldId = fieldId);
          },
          onFieldAdded: (field) {
            if (!currentSession()) return;
            setState(() => _fields.add(field));
            _farmChanged();
          },
          onFieldUpdated: (field) {
            if (!currentSession()) return;
            setState(() {
              final index = _fields.indexWhere((item) => item.id == field.id);
              if (index >= 0) _fields[index] = field;
            });
            _farmChanged();
          },
          onFieldDeleted: (id) {
            if (!currentSession()) return;
            setState(() {
              _fields.removeWhere((field) => field.id == id);
              _irrigationRoutines.remove(id);
              _irrigationEvents.removeWhere((event) => event.fieldId == id);
              if (_activeFieldId == id) {
                _activeFieldId = _fields.firstOrNull?.id;
              }
            });
            _farmChanged();
          },
        ),
      ),
    );
  }

  Future<void> _openIrrigation(BuildContext context) async {
    if (profile?.role != 'farmer') return;
    final epoch = _farmEpoch;
    bool currentSession() =>
        mounted && epoch == _farmEpoch && profile?.role == 'farmer';
    final navigator = Navigator.of(context);
    if (_fields.isEmpty) {
      await _openFields(context);
      if (!currentSession() || _fields.isEmpty) return;
    }
    final selectedId = _activeFieldId ?? _fields.first.id;
    setState(() => _activeFieldId = selectedId);
    if (!mounted) return;
    await navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => IrrigationScreen(
          storageStatus: _farmStatus,
          fields: List.unmodifiable(_fields),
          selectedFieldId: selectedId,
          routines: Map.unmodifiable(_irrigationRoutines),
          events: List.unmodifiable(_irrigationEvents),
          onFieldSelected: (fieldId) {
            if (!currentSession()) return;
            setState(() => _activeFieldId = fieldId);
          },
          onRoutinesChanged: (routines) {
            if (!currentSession()) return;
            setState(() {
              _irrigationRoutines
                ..clear()
                ..addAll(routines);
            });
            _farmChanged();
          },
          onEventsChanged: (events) {
            if (!currentSession()) return;
            setState(() => _irrigationEvents = events);
            _farmChanged();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUrdu = AppCopy.isUrdu;
    final role = profile?.role ?? 'citizen';
    final isFarmer = role == 'farmer';
    final isOfficer = role == 'pdma_officer';
    final name = profile?.name?.trim().split(RegExp(r'\s+')).first;
    final district = profile?.district?.trim();

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: SafeArea(
        child: ListView(
          padding: AppDesign.pagePadding.copyWith(top: 14, bottom: 30),
          children: [
            _brandHeader(context),
            const SizedBox(height: 24),
            _greeting(
              name: name == null || name.isEmpty ? null : name,
              district: district == null || district.isEmpty ? null : district,
              isUrdu: isUrdu,
            ),
            const SizedBox(height: 22),
            if (profile != null)
              _actionCard(
                icon: Icons.public,
                title: AppCopy.text('Explore Pakistan', 'پاکستان دریافت کریں'),
                subtitle: AppCopy.text(
                  'Browse districts and monitoring availability.',
                  'اضلاع اور معلومات کی دستیابی دیکھیں۔',
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(
                        title: Text(AppCopy.text('Explore', 'دریافت')),
                      ),
                      body: ExploreScreen(
                        profile: profile,
                        initialDistrictName: district,
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            if (isFarmer) ...[
              if (_farmAvailable) ...[
                Text(
                  _farmMessage ??
                      AppCopy.text(
                        'Load your account records before saving this workspace.',
                        'محفوظ کرنے سے پہلے اکاؤنٹ کا ریکارڈ لوڈ کریں۔',
                      ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _farmBusy
                          ? null
                          : () async {
                              if (_farmDirty || _unconfirmedSave != null) {
                                final discard = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: Text(
                                      AppCopy.text(
                                        'Replace local changes?',
                                        'مقامی تبدیلیاں بدل دیں؟',
                                      ),
                                    ),
                                    content: Text(
                                      AppCopy.text(
                                        'Reloading replaces unsaved field and watering records.',
                                        'دوبارہ لوڈ کرنے سے غیر محفوظ کھیت اور آبپاشی کا ریکارڈ بدل جائے گا۔',
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: Text(
                                          AppCopy.text('Cancel', 'منسوخ'),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: Text(
                                          AppCopy.text(
                                            'Reload',
                                            'دوبارہ لوڈ کریں',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                                if (!mounted || discard != true) return;
                              }
                              await _loadFarm();
                            },
                      child: Text(
                        AppCopy.text(
                          'Load account records',
                          'اکاؤنٹ کا ریکارڈ لوڈ کریں',
                        ),
                      ),
                    ),
                    FilledButton(
                      onPressed: _farmBusy || !_farmLoaded ? null : _saveFarm,
                      child: Text(
                        AppCopy.text(
                          'Save to account',
                          'اکاؤنٹ میں محفوظ کریں',
                        ),
                      ),
                    ),
                  ],
                ),
                if (_farmBusy) const LinearProgressIndicator(),
                const SizedBox(height: 16),
              ],
              _districtOutlook(
                district: district,
                onOpenMonitoring: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(
                        title: Text(AppCopy.text('Explore', 'دریافت')),
                      ),
                      body: ExploreScreen(
                        profile: profile,
                        initialDistrictName: district,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _actionCard(
                icon: Icons.grass,
                title: AppCopy.text('Farm fields', 'میرے کھیت'),
                subtitle: _activeField == null
                    ? AppCopy.text(
                        'Manage your fields and crop details.',
                        'اپنے کھیتوں اور فصلوں کی تفصیلات کا انتظام کریں۔',
                      )
                    : AppCopy.text(
                        'Active field: ${_activeField!.name}',
                        'فعال کھیت: ${_activeField!.name}',
                      ),
                onTap: () => _openFields(context),
              ),
              const SizedBox(height: 24),
              // Smart irrigation opens the AI irrigation advisor (M10). The
              // manual planner stays under Profile > Irrigation Plans.
              _actionCard(
                icon: Icons.water_drop_outlined,
                color: AppColors.mist,
                title: AppCopy.text('Smart irrigation', 'سمارٹ آبپاشی'),
                subtitle: AppCopy.text(
                  '7-day watering plan from the weather forecast. Ask when to irrigate.',
                  'موسم کی پیشگوئی سے 7 دن کا آبپاشی منصوبہ۔ پوچھیں کب پانی لگانا ہے۔',
                ),
                onTap: () => openIrrigationAdvisor(context),
              ),
              const SizedBox(height: 10),
              _predictionsCard(context, profile, crop: _activeField?.crop),
              const SizedBox(height: 24),
              AppSectionHeader(
                title: AppCopy.text(
                  'A good place to start',
                  'یہاں سے آغاز کریں',
                ),
              ),
              const SizedBox(height: 11),
              _actionCard(
                icon: Iconsax.activity,
                color: AppColors.greenPale,
                title: AppCopy.text('Crop advisor', 'فصلوں کا مشورہ'),
                subtitle: AppCopy.text(
                  'Ask about crops, soil, irrigation, pests, or drought.',
                  'فصلوں، مٹی، آبپاشی، کیڑوں یا خشک سالی کے بارے میں پوچھیں۔',
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdvisoryScreen()),
                ),
              ),
              const SizedBox(height: 10),
              _actionCard(
                icon: Iconsax.warning_2,
                title: AppCopy.text(
                  'Report a drought situation',
                  'خشک سالی کی صورتحال رپورٹ کریں',
                ),
                subtitle: AppCopy.text(
                  'Send a local report for review by AgriWatch.',
                  'مقامی صورتحال کی رپورٹ ایگری واچ کو جائزے کے لیے بھیجیں۔',
                ),
                onTap: () => _openReports(context),
              ),
            ] else ...[
              if (role == 'citizen') ...[
                _actionCard(
                  icon: Iconsax.activity,
                  title: AppCopy.text('Farming advisory', 'زرعی مشورہ'),
                  subtitle: AppCopy.text(
                    'Ask about crops, soil, irrigation, pests, or drought.',
                    'فصلوں، مٹی، آبپاشی، کیڑوں یا خشک سالی کے بارے میں پوچھیں۔',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      settings: const RouteSettings(name: 'farmer-advisory'),
                      builder: (_) => const AdvisoryScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _predictionsCard(context, profile),
                const SizedBox(height: 16),
              ],
              _publicOutlook(
                context,
                isOfficer: isOfficer,
                district: district == null || district.isEmpty
                    ? null
                    : district,
              ),
              const SizedBox(height: 24),
              AppSectionHeader(
                title: AppCopy.text('Explore AgriWatch', 'ایگری واچ دیکھیں'),
              ),
              const SizedBox(height: 11),
              _actionCard(
                icon: Iconsax.notification,
                title: AppCopy.text('Public alerts', 'عوامی انتباہات'),
                subtitle: AppCopy.text(
                  'Check the current availability of local alerts.',
                  'مقامی انتباہات کی دستیابی دیکھیں۔',
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AlertsScreen(standalone: true),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _actionCard(
                icon: Iconsax.note_text,
                title: AppCopy.text('Drought reports', 'خشک سالی کی رپورٹس'),
                subtitle: AppCopy.text(
                  'View or submit a report for your area.',
                  'اپنے علاقے کی رپورٹ دیکھیں یا جمع کریں۔',
                ),
                onTap: () => _openReports(context),
              ),
            ],
            const SizedBox(height: 20),
            _environmentalSummary(context, district),
            const SizedBox(height: 20),
            _dataAvailabilityNote(),
          ],
        ),
      ),
    );
  }

  Widget _brandHeader(BuildContext context) => Row(
    children: [
      Image.asset('assets/images/Agriwatch logo.png', width: 34, height: 34),
      const SizedBox(width: 8),
      Text(
        'AgriWatch',
        textDirection: TextDirection.ltr,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontFamily: AppTypography.displayFamily,
          color: AppColors.greenDark,
          fontWeight: FontWeight.w700,
        ),
      ),
      const Spacer(),
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.line),
          shape: BoxShape.circle,
        ),
        child: IconButton(
          tooltip: AppCopy.text('Open alerts', 'انتباہات کھولیں'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const AlertsScreen(standalone: true),
            ),
          ),
          icon: const Icon(Iconsax.notification, size: 19),
          color: AppColors.inkSoft,
        ),
      ),
    ],
  );

  Widget _greeting({
    required String? name,
    required String? district,
    required bool isUrdu,
  }) {
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppCopy.text(
            'YOUR LAND. YOUR TOMORROW.',
            'آپ کی زمین۔ آپ کا مستقبل۔',
          ),
          style: AppTypography.eyebrow.copyWith(
            color: AppColors.green,
            letterSpacing: isUrdu ? 0 : 1.3,
            fontFamily: isUrdu
                ? AppTypography.urduFamily
                : AppTypography.bodyFamily,
          ),
        ),
        const SizedBox(height: 9),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppCopy.text('Assalam-o-Alaikum,', 'السلام علیکم،'),
                    style:
                        (isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
                            .copyWith(color: AppColors.inkSoft),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    name ?? AppCopy.text('Welcome', 'خوش آمدید'),
                    style:
                        (isUrdu
                                ? AppTypography.urduHeroTitle
                                : AppTypography.heroTitle)
                            .copyWith(color: AppColors.greenDark),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _dateBadge(now),
          ],
        ),
        if (name == null && profile != null)
          TextButton.icon(
            icon: const Icon(Iconsax.user_edit, size: 18),
            label: Text(
              AppCopy.text('Complete your profile', 'اپنی پروفائل مکمل کریں'),
            ),
            onPressed: () async {
              final updated = await Navigator.of(context).push<UserProfile>(
                MaterialPageRoute(
                  builder: (_) => ProfileEditScreen(profile: profile!),
                ),
              );
              if (mounted && updated != null) widget.onProfileUpdated?.call();
            },
          ),
        if (district != null) ...[
          const SizedBox(height: 13),
          Row(
            children: [
              const Icon(Iconsax.location, size: 15, color: AppColors.inkSoft),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  district,
                  style: AppTypography.bodyCopy.copyWith(
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
              Text(
                AppCopy.text('PAKISTAN', 'پاکستان'),
                style: AppTypography.eyebrow.copyWith(
                  color: AppColors.inkSoft,
                  fontSize: 8,
                  letterSpacing: isUrdu ? 0 : 1.1,
                  fontFamily: isUrdu
                      ? AppTypography.urduFamily
                      : AppTypography.bodyFamily,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _dateBadge(DateTime date) => Container(
    constraints: const BoxConstraints(minWidth: 72),
    padding: const EdgeInsetsDirectional.only(start: 12),
    decoration: const BoxDecoration(
      border: BorderDirectional(start: BorderSide(color: AppColors.line)),
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            _monthLabel(date.month, AppCopy.isUrdu),
            style: AppTypography.eyebrow.copyWith(
              color: AppColors.inkSoft,
              fontSize: 8,
              letterSpacing: 1,
            ),
          ),
          Text(
            '${date.day}',
            style: AppTypography.heroTitle.copyWith(
              fontSize: 30,
              color: AppColors.greenDark,
              fontWeight: FontWeight.w400,
            ),
          ),
          Text(
            '${date.year}',
            textAlign: TextAlign.center,
            style: AppTypography.eyebrow.copyWith(
              color: AppColors.inkSoft,
              fontSize: 7,
              letterSpacing: .6,
            ),
          ),
        ],
      ),
    ),
  );

  String _monthLabel(int month, bool isUrdu) {
    const english = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    const urdu = [
      'جنوری',
      'فروری',
      'مارچ',
      'اپریل',
      'مئی',
      'جون',
      'جولائی',
      'اگست',
      'ستمبر',
      'اکتوبر',
      'نومبر',
      'دسمبر',
    ];
    return isUrdu ? urdu[month - 1] : english[month - 1];
  }

  Widget _districtOutlook({
    required String? district,
    required VoidCallback onOpenMonitoring,
  }) => Container(
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      color: AppColors.greenDark,
      image: const DecorationImage(
        image: AssetImage('assets/images/wheat-field.jpg'),
        fit: BoxFit.cover,
        opacity: .22,
      ),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Iconsax.map, color: Color(0xFFD4DDBF), size: 16),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                AppCopy.text('DISTRICT OUTLOOK', 'ضلعی صورتحال'),
                style: AppTypography.eyebrow.copyWith(
                  color: const Color(0xFFD4DDBF),
                  letterSpacing: AppCopy.isUrdu ? 0 : 1.3,
                ),
              ),
            ),
            _statusChip(
              AppCopy.text('DATA UNAVAILABLE', 'معلومات دستیاب نہیں'),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          AppCopy.text(
            'Live drought monitoring is not connected.',
            'خشک سالی کی براہ راست نگرانی منسلک نہیں۔',
          ),
          style:
              (AppCopy.isUrdu
                      ? AppTypography.urduHeroTitle
                      : AppTypography.title)
                  .copyWith(color: Colors.white, height: 1.25),
        ),
        const SizedBox(height: 8),
        Text(
          district == null
              ? AppCopy.text(
                  'Add a district to see relevant local information when monitoring becomes available.',
                  'مقامی نگرانی دستیاب ہونے پر متعلقہ معلومات کے لیے اپنا ضلع شامل کریں۔',
                )
              : AppCopy.text(
                  'Monitoring information for $district will appear here when a live source is connected.',
                  '$district کی نگرانی کی معلومات براہ راست ذریعہ منسلک ہونے پر یہاں دکھائی جائے گی۔',
                ),
          style: (AppCopy.isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
              .copyWith(color: const Color(0xFFD3DECC)),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: onOpenMonitoring,
            icon: Icon(
              AppCopy.isUrdu ? Iconsax.arrow_left_2 : Iconsax.arrow_right_3,
              size: 16,
            ),
            label: Text(
              AppCopy.text('Open monitoring', 'نگرانی کھولیں'),
              style: TextStyle(
                fontFamily: AppCopy.isUrdu
                    ? AppTypography.urduFamily
                    : AppTypography.bodyFamily,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _publicOutlook(
    BuildContext context, {
    required bool isOfficer,
    required String? district,
  }) => Container(
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      color: AppColors.greenPale,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          isOfficer ? Iconsax.shield_tick : Iconsax.global,
          color: AppColors.greenDark,
          size: 23,
        ),
        const SizedBox(height: 14),
        Text(
          isOfficer
              ? AppCopy.text('PDMA Officer', 'پی ڈی ایم اے افسر')
              : AppCopy.text(
                  'Regional drought information',
                  'علاقائی خشک سالی کی معلومات',
                ),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          district == null
              ? AppCopy.text(
                  isOfficer
                      ? 'Official dashboard tools are not available in this mobile app.'
                      : 'Live regional monitoring is not connected to this mobile app.',
                  isOfficer
                      ? 'سرکاری ڈیش بورڈ کی سہولیات اس موبائل ایپ میں دستیاب نہیں۔'
                      : 'علاقائی نگرانی کی براہ راست معلومات اس موبائل ایپ سے منسلک نہیں۔',
                )
              : AppCopy.text(
                  isOfficer
                      ? 'Official tools for $district are not available in this mobile app.'
                      : 'Live information for $district is not connected to this mobile app.',
                  isOfficer
                      ? '$district کے سرکاری ٹولز اس موبائل ایپ میں دستیاب نہیں۔'
                      : '$district کی براہ راست معلومات اس موبائل ایپ سے منسلک نہیں۔',
                ),
          style: (AppCopy.isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
              .copyWith(color: AppColors.inkSoft),
        ),
      ],
    ),
  );

  Widget _statusChip(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0x66D8E4CA)),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: AppTypography.eyebrow.copyWith(
        color: const Color(0xFFD8E4CA),
        fontSize: AppCopy.isUrdu ? 9 : 7,
        letterSpacing: AppCopy.isUrdu ? 0 : .8,
        fontFamily: AppCopy.isUrdu
            ? AppTypography.urduFamily
            : AppTypography.bodyFamily,
      ),
    ),
  );

  Widget _predictionsCard(
    BuildContext context,
    UserProfile? profile, {
    String? crop,
  }) => _actionCard(
    icon: Icons.insights_outlined,
    color: AppColors.goldPale,
    title: AppCopy.text('AI predictions', 'اے آئی پیشگوئیاں'),
    subtitle: AppCopy.text(
      'Drought chance, yield risk and crop advice for your district.',
      'آپ کے ضلع کے لیے خشک سالی کا امکان، پیداوار کا خطرہ اور فصل کے مشورے۔',
    ),
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PredictionsHubScreen(profile: profile, crop: crop),
      ),
    ),
  );

  Widget _actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color color = AppColors.surface,
  }) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.greenPale,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: AppColors.greenDark, size: 21),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.fieldLabel.copyWith(
                      color: AppColors.ink,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style:
                        (AppCopy.isUrdu
                                ? AppTypography.urdu
                                : AppTypography.bodyCopy)
                            .copyWith(
                              color: AppColors.inkSoft,
                              fontSize: AppCopy.isUrdu ? 11 : 12,
                            ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            Icon(
              AppCopy.isUrdu ? Iconsax.arrow_left_2 : Iconsax.arrow_right_3,
              color: AppColors.inkSoft,
              size: 18,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _environmentalSummary(BuildContext context, String? district) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(
            title: AppCopy.text('District monitoring', 'ضلع کی نگرانی'),
          ),
          const SizedBox(height: 10),
          for (final item in [
            (
              Icons.cloud_outlined,
              AppCopy.text('Weather', 'موسم'),
              ExploreTopic.rainfall,
              ExploreDetail.weather,
            ),
            (
              Icons.water_drop_outlined,
              AppCopy.text('District soil moisture', 'ضلع کی مٹی کی نمی'),
              ExploreTopic.soilMoisture,
              ExploreDetail.overview,
            ),
            (
              Icons.grass,
              AppCopy.text('Vegetation · NDVI', 'نباتات · این ڈی وی آئی'),
              ExploreTopic.vegetation,
              ExploreDetail.overview,
            ),
          ]) ...[
            _actionCard(
              icon: item.$1,
              title: item.$2,
              subtitle: AppCopy.text(
                'Data unavailable · open district details',
                'معلومات دستیاب نہیں · ضلع کی تفصیل کھولیں',
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: Text(item.$2)),
                    body: ExploreScreen(
                      profile: profile,
                      initialDistrictName: district,
                      initialTopic: item.$3,
                      initialDetail: item.$4,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      );

  Widget _dataAvailabilityNote() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Icon(Iconsax.info_circle, size: 15, color: AppColors.inkSoft),
      const SizedBox(width: 7),
      Expanded(
        child: Text(
          AppCopy.text(
            'Live local conditions are not connected yet.',
            'مقامی حالات کی براہ راست معلومات ابھی منسلک نہیں۔',
          ),
          style: (AppCopy.isUrdu ? AppTypography.urdu : AppTypography.bodyCopy)
              .copyWith(color: AppColors.inkSoft, fontSize: 11),
        ),
      ),
    ],
  );

  void _openReports(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ComplaintsScreen(
          profile: profile,
          onProfileUpdated: onProfileUpdated,
        ),
      ),
    );
  }
}
