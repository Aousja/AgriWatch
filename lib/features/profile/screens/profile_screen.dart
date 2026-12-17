import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/config/supabase_config.dart';
import '../../auth/services/supabase_account.dart';
import 'package:flutter/material.dart';
import 'package:agriwatch/core/design/app_icons.dart';

import '../../../core/design/app_design.dart';
import '../../auth/widgets/confirm_sign_out.dart';
import '../../language/language_screen.dart';
import '../../complaints/screens/complaints_screen.dart';
import '../models/user_profile.dart';
import 'settings_screen.dart';
import 'app_information_screen.dart';
import 'notifications_screen.dart';
import 'text_size_screen.dart';
import '../../../core/services/local_storage_service.dart';
import '../../../core/services/push_notification_service.dart';
import 'profile_edit_screen.dart';
import '../../../core/design/workflow_copy.dart';

class ProfileScreen extends StatefulWidget {
  final UserProfile? profile;
  final VoidCallback? onProfileUpdated;
  final VoidCallback? onOpenFields;
  final VoidCallback? onOpenIrrigation;

  const ProfileScreen({
    super.key,
    this.profile,
    this.onProfileUpdated,
    this.onOpenFields,
    this.onOpenIrrigation,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserProfile? _editedProfile;

  UserProfile? get _profile => _editedProfile ?? widget.profile;

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile != widget.profile) _editedProfile = null;
  }

  Future<void> _editProfile() async {
    final profile = _profile;
    if (profile == null) return;
    final updated = await Navigator.push<UserProfile>(
      context,
      MaterialPageRoute(builder: (_) => ProfileEditScreen(profile: profile)),
    );
    if (!mounted || updated == null) return;
    setState(() => _editedProfile = updated);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(WorkflowCopy.text('Profile saved'))));
    widget.onProfileUpdated?.call();
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseConfig.useNativeAuth
        ? null
        : FirebaseAuth.instance.currentUser;
    final supabaseUser = SupabaseConfig.useNativeAuth
        ? SupabaseAccount.user
        : null;
    final displayName = _valueOr(
      _profile?.name,
      WorkflowCopy.text('AgriWatch user'),
    );
    final contact = _firstAvailable([
      _profile?.phoneNumber,
      supabaseUser?.phone,
      user?.phoneNumber,
    ], fallback: WorkflowCopy.text('Not provided'));
    const contactLabel = 'Mobile number';
    final district = _valueOr(
      _profile?.district,
      WorkflowCopy.text('District not set'),
    );
    final email = _firstAvailable([
      _profile?.email,
      supabaseUser?.email,
      user?.email,
    ], fallback: WorkflowCopy.text('Not provided'));
    final role = switch (_profile?.role) {
      'farmer' => 'Farmer',
      'authority' || 'pdma_officer' || 'ngo' => 'Authority / Organization',
      'admin' => 'Account',
      _ => 'Citizen',
    };

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: AppDesign.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                Text(
                  AppCopy.text('YOUR AGRIWATCH', 'آپ کا ایگری واچ'),
                  style: const TextStyle(
                    color: AppDesign.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppCopy.text('A little about you.', 'آپ کے بارے میں۔'),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppDesign.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppCopy.text(
                    'Your details and account preferences.',
                    'آپ کی معلومات اور اکاؤنٹ کی ترجیحات۔',
                  ),
                  style: const TextStyle(color: AppDesign.muted, height: 1.45),
                ),
                const SizedBox(height: 20),
                _profileHeader(
                  context,
                  displayName: displayName,
                  role: WorkflowCopy.text(role),
                  district: district,
                ),
                const SizedBox(height: 24),
                _listSurface([
                  _accountRow(
                    context,
                    icon: Iconsax.note_text,
                    title: 'My Reports',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ComplaintsScreen(
                          profile: _profile,
                          onProfileUpdated: widget.onProfileUpdated,
                        ),
                      ),
                    ),
                  ),
                  if (_profile?.role == 'farmer' && widget.onOpenFields != null)
                    _accountRow(
                      context,
                      icon: Iconsax.map,
                      title: 'My Fields',
                      onTap: widget.onOpenFields,
                    ),
                  if (_profile?.role == 'farmer' &&
                      widget.onOpenIrrigation != null)
                    _accountRow(
                      context,
                      icon: Iconsax.drop,
                      title: 'Irrigation Plans',
                      onTap: widget.onOpenIrrigation,
                    ),
                ]),
                const SizedBox(height: 24),
                _sectionTitle('Personal Information'),
                const SizedBox(height: 9),
                _personalInformationCard(
                  contactLabel: contactLabel,
                  contact: contactLabel == 'Mobile number'
                      ? _maskPhone(contact)
                      : contact,
                  district: district,
                  email: email,
                ),
                const SizedBox(height: 24),
                _sectionTitle('Settings & Account'),
                const SizedBox(height: 9),
                _settingsCard(context),
                const SizedBox(height: 24),
                _sectionTitle('Help Center & Support'),
                const SizedBox(height: 9),
                _listSurface([
                  _accountRow(
                    context,
                    icon: Iconsax.message_question,
                    title: 'Help & FAQ',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AppInformationScreen(
                          section: AppInformation.help,
                        ),
                      ),
                    ),
                  ),
                  _accountRow(
                    context,
                    icon: Iconsax.info_circle,
                    title: 'About AgriWatch',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const AppInformationScreen(
                          section: AppInformation.about,
                        ),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 24),
                _logoutRow(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileHeader(
    BuildContext context, {
    required String displayName,
    required String role,
    required String district,
  }) {
    final photoUrl = _profile?.photoUrl?.trim();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppDesign.greenSoft,
        borderRadius: BorderRadius.circular(AppDesign.radius),
        border: Border.all(color: AppDesign.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 38,
                backgroundColor: Colors.white,
                foregroundImage: photoUrl == null || photoUrl.isEmpty
                    ? null
                    : NetworkImage(photoUrl),
                child: Text(
                  _initials(displayName),
                  style: const TextStyle(
                    color: AppDesign.greenDark,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Iconsax.user,
                          size: 15,
                          color: AppDesign.greenDark,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            role,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppDesign.greenDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppDesign.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Iconsax.location,
                          size: 15,
                          color: AppDesign.muted,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            district,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppDesign.muted,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: _editProfile,
                tooltip: WorkflowCopy.text('Edit profile'),
                constraints: const BoxConstraints.tightFor(
                  width: 48,
                  height: 48,
                ),
                icon: const Icon(Iconsax.edit_2, color: AppDesign.greenDark),
              ),
            ],
          ),
          if (_profile?.accessGranted == true) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .72),
                borderRadius: BorderRadius.circular(AppDesign.radiusSmall),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Iconsax.shield_tick,
                    size: 16,
                    color: AppDesign.greenDark,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    AppCopy.text(
                      'Verified application access',
                      'تصدیق شدہ ایپ رسائی',
                    ),
                    style: const TextStyle(
                      color: AppDesign.greenDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _editProfile,
            icon: const Icon(Iconsax.edit_2),
            label: Text(WorkflowCopy.text('Edit profile')),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: AppDesign.greenDark,
              side: const BorderSide(color: AppDesign.border),
            ),
          ),
        ],
      ),
    );
  }

  Widget _personalInformationCard({
    required String contactLabel,
    required String contact,
    required String district,
    required String email,
  }) {
    return _card([
      _informationRow(
        icon: Iconsax.call,
        label: contactLabel,
        value: contact,
        ltr: contactLabel == 'Mobile number',
      ),
      _informationRow(
        icon: Iconsax.sms,
        label: 'Email',
        value: email,
        ltr: true,
      ),
      _informationRow(
        icon: Iconsax.location,
        label: 'District & region',
        value: district,
      ),
    ]);
  }

  Widget _informationRow({
    required IconData icon,
    required String label,
    required String value,
    bool ltr = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Icon(icon, color: AppDesign.greenDark, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  WorkflowCopy.text(label),
                  style: const TextStyle(
                    color: AppDesign.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  textDirection: ltr ? TextDirection.ltr : null,
                  style: const TextStyle(
                    color: AppDesign.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minVerticalPadding: 7,
      horizontalTitleGap: 10,
      minLeadingWidth: 28,
      leading: SizedBox(
        width: 28,
        height: 28,
        child: Icon(icon, color: AppDesign.greenDark, size: 19),
      ),
      title: Text(
        WorkflowCopy.text(title),
        style: const TextStyle(
          color: AppDesign.ink,
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle:
          (subtitle ?? (onTap == null ? 'Unavailable in this app' : null)) ==
              null
          ? null
          : Text(
              WorkflowCopy.text(subtitle ?? 'Unavailable in this app'),
              style: const TextStyle(color: AppDesign.muted, fontSize: 12),
            ),
      trailing:
          trailing ?? const Icon(Icons.chevron_right, color: AppDesign.muted),
      onTap: onTap ?? () => _showUnavailable(context),
    );
  }

  Widget _logoutRow(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppDesign.radius),
      child: InkWell(
        onTap: () => _signOut(context),
        borderRadius: BorderRadius.circular(AppDesign.radius),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.red.shade100),
          ),
          child: Row(
            children: [
              Icon(Iconsax.logout, color: Colors.red.shade700, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  WorkflowCopy.text('Sign out'),
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.red.shade300),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppDesign.border),
      ),
      child: Column(children: _withDividers(children, indent: 52)),
    );
  }

  Widget _listSurface(List<Widget> children) {
    return Container(
      color: Colors.white,
      child: Column(children: _withDividers(children, indent: 40)),
    );
  }

  Widget _settingsCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppDesign.border),
          bottom: BorderSide(color: AppDesign.border),
        ),
      ),
      child: Column(
        children: [
          _settingsGroupLabel('Preferences'),
          _accountRow(
            context,
            icon: Iconsax.language_square,
            title: 'App Language',
            trailing: _valueTrailing(
              WorkflowCopy.text(AppCopy.isUrdu ? 'Urdu' : 'English'),
            ),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const LanguageScreen(returnToPrevious: true),
                ),
              );
              if (mounted) setState(() {});
            },
          ),
          _accountRow(
            context,
            icon: Icons.text_fields,
            title: 'Text size',
            trailing: ValueListenableBuilder<int>(
              valueListenable: LocalStorageService.textSize,
              builder: (_, level, _) =>
                  _valueTrailing('$level · ${TextSizeScreen.label(level)}'),
            ),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const TextSizeScreen())),
          ),
          _accountRow(
            context,
            icon: Iconsax.notification,
            title: 'Notifications',
            trailing: ValueListenableBuilder<bool>(
              valueListenable: PushNotificationService.enabled,
              builder: (_, on, _) => _valueTrailing(
                on ? AppCopy.text('On', 'آن') : AppCopy.text('Off', 'بند'),
              ),
            ),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          ),
          _settingsDivider(),
          _settingsGroupLabel('Security'),
          _accountRow(
            context,
            icon: Iconsax.security_safe,
            title: 'Privacy & Security',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    const AppInformationScreen(section: AppInformation.privacy),
              ),
            ),
          ),
          _accountRow(
            context,
            icon: Iconsax.setting_2,
            title: 'Account & Security',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const SettingsScreen(accountOnly: true),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingsGroupLabel(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 3),
        child: Text(
          WorkflowCopy.text(title).toUpperCase(),
          style: const TextStyle(
            color: AppDesign.muted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
          ),
        ),
      ),
    );
  }

  Widget _settingsDivider() {
    return const Divider(height: 1, indent: 16, endIndent: 16);
  }

  Widget _valueTrailing(String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppDesign.greenDark,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 8),
        const Icon(Icons.chevron_right, color: AppDesign.muted),
      ],
    );
  }

  List<Widget> _withDividers(List<Widget> children, {required double indent}) {
    final items = <Widget>[];
    for (var index = 0; index < children.length; index++) {
      if (index > 0) {
        items.add(Divider(height: 1, indent: indent, endIndent: 16));
      }
      items.add(children[index]);
    }
    return items;
  }

  Widget _sectionTitle(String title) {
    return Text(
      WorkflowCopy.text(title),
      style: const TextStyle(
        color: AppDesign.ink,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  String _valueOr(String? value, String fallback) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? fallback : trimmed;
  }

  String _maskPhone(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7) return value;
    return '${digits.substring(0, 4)} ••• ••${digits.substring(digits.length - 2)}';
  }

  String _firstAvailable(List<String?> values, {required String fallback}) {
    for (final value in values) {
      final trimmed = value?.trim();
      if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    }
    return fallback;
  }

  String _initials(String value) {
    final words = value.trim().split(RegExp(r'\s+'));
    if (words.length > 1) {
      return '${words.first[0]}${words.last[0]}'.toUpperCase();
    }
    return value.isEmpty ? 'A' : value[0].toUpperCase();
  }

  void _showUnavailable(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          WorkflowCopy.text('This option is not available in this app.'),
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    await signOutToAuthentication(context);
  }
}
