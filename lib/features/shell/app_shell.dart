import 'dart:async';
import 'package:flutter/material.dart';
import 'package:agriwatch/core/design/app_icons.dart';

import '../../core/design/app_design.dart';
import '../explore/explore_screen.dart';
import '../complaints/complaints_screen.dart';
import '../home/home_screen.dart';
import '../profile/models/user_profile.dart';
import '../profile/screens/profile_screen.dart';
import '../profile/services/user_profile_service.dart';
import 'shell_profile_view.dart';
import '../../core/services/local_storage_service.dart';
import '../authority/authority_workspace.dart';
import '../auth/services/supabase_account.dart';

class AppShell extends StatefulWidget {
  final Future<UserProfile?> Function(bool forceRefresh)? profileLoader;
  const AppShell({super.key, this.profileLoader});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;
  final _homeKey = GlobalKey<HomeScreenState>();
  late Future<UserProfile?> _profileFuture;
  StreamSubscription<String?>? _sessionSubscription;
  bool _profileLoading = false;
  String? _accountUid;
  bool _wasBackgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _accountUid = widget.profileLoader == null
        ? SupabaseAccount.currentId
        : null;
    _profileFuture = _readProfile(false, 'startup');
    if (widget.profileLoader == null) {
      var firstEvent = true;
      _sessionSubscription = SupabaseAccount.accountChanges.listen((accountId) {
        if (!mounted) return;
        // Firebase immediately emits the current session on subscription.
        if (firstEvent) {
          firstEvent = false;
          if (accountId == _accountUid) return;
        }
        if (accountId != _accountUid) {
          _accountUid = accountId;
          _refreshProfile(reason: 'account-change', replacePending: true);
        } else if (accountId != null) {
          _refreshProfile(reason: 'token-change');
        }
      });
    }
  }

  Future<UserProfile?> _loadProfile(bool forceRefresh) {
    if (widget.profileLoader != null) {
      return widget.profileLoader!(forceRefresh);
    }
    final accountId = SupabaseAccount.currentId;
    if (accountId == null) {
      return Future.error(StateError('Session unavailable'));
    }
    return UserProfileService()
        .fetchProfile(accountId, forceRefresh: forceRefresh)
        .timeout(const Duration(seconds: 10));
  }

  int _profileReadGeneration = 0;

  Future<UserProfile?> _readProfile(bool forceRefresh, String reason) async {
    final generation = ++_profileReadGeneration;
    _profileLoading = true;
    assert(() {
      debugPrint(
        '[AppShell] profile read: $reason; shell=${identityHashCode(this)}',
      );
      return true;
    }());
    try {
      return await _loadProfile(forceRefresh);
    } finally {
      if (generation == _profileReadGeneration) _profileLoading = false;
    }
  }

  void _refreshProfile({
    bool forceRefresh = false,
    String reason = 'profile-update',
    bool replacePending = false,
  }) {
    if (!mounted || (_profileLoading && !replacePending)) return;
    setState(() {
      _profileFuture = _readProfile(forceRefresh, reason);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Inactive includes system overlays; refresh only after a real background.
    if (state == AppLifecycleState.paused) _wasBackgrounded = true;
    if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      _wasBackgrounded = false;
      _refreshProfile(forceRefresh: true, reason: 'resume');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sessionSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProfile?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        final profile = snapshot.data;
        if (snapshot.connectionState == ConnectionState.done &&
            profile != null &&
            {'authority', 'pdma_officer', 'ngo'}.contains(profile.role)) {
          return AuthorityWorkspace(
            key: ValueKey(profile.uid),
            profile: profile,
            onProfileUpdated: () => _refreshProfile(forceRefresh: true),
          );
        }
        return _personalShell(context);
      },
    );
  }

  Widget _personalShell(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocalStorageService.language,
      // Back on another tab returns to Home; back on Home leaves the app.
      builder: (context, language, _) => PopScope(
        canPop: _selectedIndex == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _selectedIndex = 0);
        },
        child: Scaffold(
          body: ShellProfileView(
            key: ValueKey(_accountUid),
            future: _profileFuture,
            onRetry: () => _refreshProfile(forceRefresh: true, reason: 'retry'),
            builder: (profile) {
              final pages = [
                HomeScreen(
                  key: _homeKey,
                  profile: profile,
                  onProfileUpdated: () => _refreshProfile(),
                ),
                ExploreScreen(profile: profile),
                ComplaintsScreen(
                  profile: profile,
                  onProfileUpdated: () => _refreshProfile(),
                ),
                ProfileScreen(
                  profile: profile,
                  onOpenFields: () => _homeKey.currentState?.openFields(),
                  onOpenIrrigation: () =>
                      _homeKey.currentState?.openIrrigation(),
                  onProfileUpdated: () => _refreshProfile(forceRefresh: true),
                ),
              ];
              return IndexedStack(index: _selectedIndex, children: pages);
            },
          ),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Container(
              decoration: BoxDecoration(
                color: AppDesign.canvas,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppDesign.border),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 18,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: NavigationBar(
                backgroundColor: AppDesign.canvas,
                indicatorColor: AppDesign.greenSoft,
                elevation: 0,
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) =>
                    setState(() => _selectedIndex = index),
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Iconsax.home_2),
                    selectedIcon: const Icon(Iconsax.home_25),
                    label: AppCopy.text('Home', 'ہوم'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Iconsax.map),
                    selectedIcon: const Icon(Iconsax.map),
                    label: AppCopy.text('Explore', 'دریافت'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Iconsax.note_text),
                    selectedIcon: const Icon(Iconsax.note_215),
                    label: AppCopy.text('Reports', 'رپورٹس'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Iconsax.profile_circle),
                    selectedIcon: const Icon(Iconsax.profile_circle5),
                    label: AppCopy.text('Profile', 'پروفائل'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
