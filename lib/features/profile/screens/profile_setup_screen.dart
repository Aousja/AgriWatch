import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:agriwatch/core/design/app_icons.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_components.dart';
import '../../../core/design/app_design.dart';
import '../../../core/design/app_typography.dart';
import '../../../core/services/local_storage_service.dart';
import '../../shell/app_shell.dart';
import '../models/user_profile.dart';
import '../services/user_profile_service.dart';
import 'access_request_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  final User? user;
  final supabase.User? supabaseUser;
  final Future<void> Function(UserProfile)? saveProfile;
  final VoidCallback? onCompleted;

  const ProfileSetupScreen({
    super.key,
    this.user,
    this.supabaseUser,
    this.saveProfile,
    this.onCompleted,
  }) : assert((user == null) != (supabaseUser == null));

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  String get _accountId => widget.supabaseUser?.id ?? widget.user!.uid;
  String? get _phone => widget.supabaseUser?.phone ?? widget.user?.phoneNumber;
  String? get _email => widget.supabaseUser?.email ?? widget.user?.email;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _districtController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final UserProfileService _userProfileService = UserProfileService();
  bool _isSaving = false;
  String? _selectedRole;
  int _step = 0;
  final ScrollController _scrollController = ScrollController();

  void _goToStep(int step) {
    setState(() => _step = step);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  bool get _isUrdu => LocalStorageService.getLanguage() == 'ur';
  TextDirection get _direction =>
      _isUrdu ? TextDirection.rtl : TextDirection.ltr;

  String _copy(String english, String urdu) => _isUrdu ? urdu : english;

  Future<void> _openInstitutionalAccess() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const AccessRequestScreen()),
    );
  }

  Future<void> _saveProfile() async {
    if (_isSaving) return;
    if (_step != 2 ||
        _nameController.text.trim().isEmpty ||
        _selectedRole == null) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      final profile = UserProfile(
        uid: _accountId,
        name: _nameController.text.trim(),
        phoneNumber: _phone,
        email: _email,
        photoUrl: widget.user?.photoURL,
        role: _selectedRole!,
        district: _districtController.text.trim().isEmpty
            ? null
            : _districtController.text.trim(),
        createdAt: DateTime.now(),
      );

      // Keep the existing idempotent profile creation and backend selection.
      if (widget.saveProfile != null) {
        await widget.saveProfile!(profile);
      } else {
        final existing = await _userProfileService.fetchProfile(_accountId);
        if (existing == null) await _userProfileService.createProfile(profile);
      }

      if (!mounted) return;
      if (widget.onCompleted != null) {
        widget.onCompleted!();
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AppShell()),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _copy(
              'Unable to save profile. Your entries are kept. Please retry.',
              'پروفائل محفوظ نہیں ہو سکا۔ آپ کی معلومات برقرار ہیں۔ دوبارہ کوشش کریں۔',
            ),
          ),
          backgroundColor: AppColors.clay,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _districtController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _direction,
      child: Scaffold(
        backgroundColor: AppDesign.canvas,
        appBar: AppBar(
          backgroundColor: AppDesign.canvas,
          leading: _step > 0
              ? IconButton(
                  tooltip: _copy('Previous step', 'پچھلا مرحلہ'),
                  onPressed: _isSaving ? null : () => _goToStep(_step - 1),
                  icon: Icon(
                    _isUrdu ? Iconsax.arrow_right_3 : Iconsax.arrow_left,
                  ),
                )
              : null,
          title: Text(
            _copy('STEP ${_step + 1} OF 3', 'مرحلہ ${_step + 1} از 3'),
            style: AppTypography.eyebrow.copyWith(
              color: AppDesign.muted,
              letterSpacing: _isUrdu ? 0 : 1.2,
              fontFamily: _isUrdu
                  ? AppTypography.urduFamily
                  : AppTypography.bodyFamily,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _progressIndicator(),
                    const SizedBox(height: 22),
                    if (_step == 0)
                      _roleStep()
                    else if (_step == 1)
                      _profileStep()
                    else
                      _reviewStep(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _progressIndicator() => ClipRRect(
    borderRadius: BorderRadius.circular(99),
    child: LinearProgressIndicator(
      value: (_step + 1) / 3,
      minHeight: 3,
      backgroundColor: AppColors.line,
      valueColor: const AlwaysStoppedAnimation(AppColors.green),
    ),
  );

  Widget _roleStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(
        eyebrow: _copy('MAKE IT YOURS', 'اپنا بنائیں'),
        title: _copy(
          'How will you use AgriWatch?',
          'آپ ایگری واچ کیسے استعمال کریں گے؟',
        ),
        copy: _copy(
          'Choose the experience that fits you. Institutional access requires separate approval.',
          'اپنے لیے موزوں تجربہ منتخب کریں۔ ادارہ جاتی رسائی کے لیے الگ منظوری درکار ہے۔',
        ),
      ),
      const SizedBox(height: 20),
      _roleCard(
        role: 'farmer',
        title: _copy('I’m a Farmer', 'میں کسان ہوں'),
        description: _copy(
          'Crop advice, irrigation guidance, drought monitoring and field reports.',
          'فصلوں کے مشورے، آبپاشی کی رہنمائی، خشک سالی کی نگرانی اور کھیتوں کی رپورٹس۔',
        ),
        icon: Iconsax.tree,
        iconColor: AppColors.green,
        iconBackground: AppColors.greenPale,
      ),
      const SizedBox(height: 10),
      _roleCard(
        role: 'citizen',
        title: _copy('General Public', 'عام عوام'),
        description: _copy(
          'Regional drought awareness, public alerts and community reporting.',
          'علاقائی خشک سالی کی آگاہی، عوامی انتباہات اور کمیونٹی رپورٹس۔',
        ),
        icon: Iconsax.global,
        iconColor: AppColors.blue,
        iconBackground: const Color(0xFFE3EFF2),
      ),
      const SizedBox(height: 18),
      _institutionalAccessCard(),
      const SizedBox(height: 4),
      AppButton(
        label: _selectedRole == null
            ? _copy(
                'Choose a role to continue',
                'آگے بڑھنے کے لیے کردار منتخب کریں',
              )
            : _copy(
                'Continue as ${_selectedRole == 'farmer' ? 'Farmer' : 'General Public'}',
                _selectedRole == 'farmer'
                    ? 'کسان کے طور پر آگے بڑھیں'
                    : 'عام شہری کے طور پر آگے بڑھیں',
              ),
        onPressed: _selectedRole == null ? null : () => _goToStep(1),
        icon: Icon(_isUrdu ? Iconsax.arrow_left_2 : Iconsax.arrow_right_3),
      ),
    ],
  );

  Widget _heading({
    required String eyebrow,
    required String title,
    required String copy,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        style: AppTypography.eyebrow.copyWith(
          color: AppColors.green,
          letterSpacing: _isUrdu ? 0 : AppTypography.eyebrow.letterSpacing,
          fontFamily: _isUrdu
              ? AppTypography.urduFamily
              : AppTypography.bodyFamily,
        ),
      ),
      const SizedBox(height: 9),
      Text(
        title,
        style: (_isUrdu ? AppTypography.urduHeroTitle : AppTypography.title)
            .copyWith(color: AppColors.ink),
      ),
      const SizedBox(height: 9),
      Text(
        copy,
        style: (_isUrdu ? AppTypography.urdu : AppTypography.bodyCopy).copyWith(
          color: AppColors.inkSoft,
        ),
      ),
    ],
  );

  Widget _roleCard({
    required String role,
    required String title,
    required String description,
    required IconData icon,
    required Color iconColor,
    required Color iconBackground,
  }) {
    final selected = _selectedRole == role;
    return Semantics(
      button: true,
      selected: selected,
      label: '$title. $description',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _selectedRole = role),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 122),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFFF0F6EF)
                  : Colors.white.withValues(alpha: .7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? AppColors.green : AppColors.line,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: iconBackground,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: iconColor, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description,
                        style: TextStyle(
                          color: AppColors.inkSoft,
                          fontSize: _isUrdu ? 12 : 10,
                          height: _isUrdu ? 2 : 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.green : Colors.transparent,
                    shape: BoxShape.circle,
                    border: selected ? null : Border.all(color: AppColors.line),
                  ),
                  child: selected
                      ? const Icon(
                          Iconsax.tick_circle,
                          size: 15,
                          color: Colors.white,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _institutionalAccessCard() => Container(
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 9),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.greenDark,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Iconsax.building,
                  color: Colors.white,
                  size: 17,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _copy('Institutional Access', 'ادارہ جاتی رسائی'),
                      style: AppTypography.fieldLabel.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      _copy(
                        'Separate pathways for verified organizations',
                        'تصدیق شدہ اداروں کے لیے الگ راستے',
                      ),
                      style: TextStyle(
                        fontSize: _isUrdu ? 10 : 8,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.line),
        InkWell(
          onTap: _openInstitutionalAccess,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.greenPale,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Iconsax.shield_tick,
                    color: AppColors.greenDark,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _copy('PDMA Officer', 'پی ڈی ایم اے افسر'),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _copy(
                          'Verified official access',
                          'تصدیق شدہ سرکاری رسائی',
                        ),
                        style: TextStyle(
                          fontSize: _isUrdu ? 10 : 8,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  _isUrdu ? Iconsax.arrow_left_2 : Iconsax.arrow_right_3,
                  size: 17,
                  color: AppColors.inkSoft,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _profileStep() => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading(
          eyebrow: _copy('ABOUT YOU', 'آپ کے بارے میں'),
          title: _copy(
            'Let’s set up your profile',
            'آئیے آپ کا پروفائل بنائیں',
          ),
          copy: _copy(
            'Just the essentials, so alerts and advice are relevant to where you live.',
            'صرف ضروری معلومات تاکہ انتباہات اور مشورے آپ کے علاقے کے مطابق ہوں۔',
          ),
        ),
        const SizedBox(height: 20),
        AppTextField(
          controller: _nameController,
          label: _copy('Full name', 'پورا نام'),
          prefixIcon: const Icon(Iconsax.user, size: 19),
          textInputAction: TextInputAction.next,
          validator: (value) => value == null || value.trim().isEmpty
              ? _copy('Please enter your name.', 'براہ کرم اپنا نام درج کریں۔')
              : null,
        ),
        const SizedBox(height: 13),
        _phoneField(),
        const SizedBox(height: 13),
        AppTextField(
          controller: _districtController,
          label: _copy('District (optional)', 'ضلع (اختیاری)'),
          prefixIcon: const Icon(Iconsax.location, size: 19),
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 21),
        AppButton(
          label: _copy('Continue', 'جاری رکھیں'),
          icon: Icon(_isUrdu ? Iconsax.arrow_left_2 : Iconsax.arrow_right_3),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              FocusScope.of(context).unfocus();
              _goToStep(2);
            }
          },
          isLoading: _isSaving,
        ),
      ],
    ),
  );

  Widget _reviewStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _heading(
        eyebrow: _copy('ONE LAST LOOK', 'آخری جائزہ'),
        title: _copy('Review your details', 'اپنی معلومات کا جائزہ لیں'),
        copy: _copy(
          'Confirm these details before saving your profile.',
          'پروفائل محفوظ کرنے سے پہلے معلومات کی تصدیق کریں۔',
        ),
      ),
      const SizedBox(height: 20),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _nameController.text.trim(),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(
              _selectedRole == 'farmer'
                  ? _copy('Farmer', 'کسان')
                  : _copy('Citizen', 'شہری'),
            ),
            const SizedBox(height: 12),
            Text(
              _districtController.text.trim().isEmpty
                  ? _copy('District not set', 'ضلع مقرر نہیں')
                  : _districtController.text.trim(),
            ),
            if (_phone?.isNotEmpty == true)
              Text(_phone!, textDirection: TextDirection.ltr),
            if (_email?.isNotEmpty == true)
              Text(_email!, textDirection: TextDirection.ltr),
            Text(_isUrdu ? 'زبان: اردو' : 'Language: English'),
            TextButton(
              onPressed: _isSaving ? null : () => _goToStep(1),
              child: Text(_copy('Edit details', 'معلومات تبدیل کریں')),
            ),
            TextButton(
              onPressed: _isSaving ? null : () => _goToStep(0),
              child: Text(_copy('Edit role', 'کردار تبدیل کریں')),
            ),
          ],
        ),
      ),
      if (_selectedRole == 'farmer') ...[
        const SizedBox(height: 16),
        Text(
          _copy(
            'After saving, open My Fields in Profile to enter your crop and watering plan.',
            'محفوظ کرنے کے بعد پروفائل میں میرے کھیت کھول کر فصل اور آبپاشی کا منصوبہ درج کریں۔',
          ),
        ),
      ],
      const SizedBox(height: 24),
      AppButton(
        label: _copy(
          'Confirm and save profile',
          'تصدیق کریں اور پروفائل محفوظ کریں',
        ),
        onPressed: _isSaving ? null : _saveProfile,
        isLoading: _isSaving,
      ),
    ],
  );

  Widget _phoneField() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        _copy('Phone number', 'فون نمبر'),
        style: _isUrdu
            ? AppTypography.urduFieldLabel
            : AppTypography.fieldLabel,
      ),
      const SizedBox(height: 7),
      TextFormField(
        initialValue: _phone ?? '',
        readOnly: true,
        textDirection: TextDirection.ltr,
        style: AppTypography.fieldInput.copyWith(color: AppColors.ink),
        decoration: InputDecoration(
          prefixIcon: const Icon(Iconsax.call, size: 19),
          suffixIcon: Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _phone?.isNotEmpty == true
                      ? Iconsax.tick_circle
                      : Iconsax.info_circle,
                  size: 15,
                  color: AppColors.green,
                ),
                const SizedBox(width: 4),
                Text(
                  _phone?.isNotEmpty == true
                      ? _copy('Verified', 'تصدیق شدہ')
                      : _copy('Not linked', 'منسلک نہیں'),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: AppColors.green,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
