import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_profile.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/user_preferences.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/edit_preferences_page.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/personalization_summary_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoading = true;
  bool _loggingOut = false;
  String? _profileError;
  String? _preferencesError;
  UserAccount? _account;
  UserPreferences? _preferences;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final profileFuture = AppDependencies.getProfile();
    final preferencesFuture = AppDependencies.getUserPreferences();
    final profileRes = await profileFuture;
    final prefRes = await preferencesFuture;

    if (!mounted) return;

    UserAccount? acc;
    UserPreferences? prefs;

    if (profileRes case Success(:final data)) {
      acc = data;
    }
    if (prefRes case Success(:final data)) {
      prefs = data;
    }

    setState(() {
      _isLoading = false;
      _account = acc ?? _account;
      _preferences = prefs ?? _preferences;
      _profileError = switch (profileRes) {
        ResultFailure(:final failure) => failure.message,
        _ => null,
      };
      _preferencesError = switch (prefRes) {
        ResultFailure(:final failure) => failure.message,
        _ => null,
      };
    });
  }

  Future<void> _openEditProfile() async {
    final updatedAccount = await Navigator.of(context).push<UserAccount>(
      MaterialPageRoute<UserAccount>(
        builder: (_) => EditProfilePage(account: _account),
      ),
    );
    if (!mounted) return;
    if (updatedAccount != null) {
      setState(() => _account = updatedAccount);
    } else {
      await _loadProfileData();
    }
  }

  Future<void> _openEditPreferences() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditPreferencesPage(preferences: _preferences),
      ),
    );
    _loadProfileData();
  }

  void _openPersonalizationSummary() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PersonalizationSummaryPage(),
      ),
    );
  }

  void _openPreviewSettings({bool notifications = false}) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            VisitorPreviewSettingsPage(notifications: notifications),
      ),
    );
  }

  Future<void> _handleLogout() async {
    if (_loggingOut) return;
    if (!await confirmDashLogout(context) || !mounted) return;
    setState(() => _loggingOut = true);
    try {
      await AppDependencies.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginPage()),
        (route) => false,
      );
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Chưa đăng xuất được. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  String get _initials {
    final name = _account?.fullName.trim() ?? '';
    if (name.isEmpty) return 'WF';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  String get _preferencesSubtitle {
    if (_preferences == null || !_preferences!.isConfigured) {
      return 'Thiết lập sở thích của bạn';
    }
    final mode = RouteMode.fromPreference(_preferences!.routeMode).label;
    if (_preferences!.preferredCategoryNames.isEmpty) return mode;

    final parsedCats = _preferences!.preferredCategoryNames.take(2).join(', ');

    if (parsedCats.isEmpty) return mode;
    return '$parsedCats • $mode';
  }

  @override
  Widget build(BuildContext context) => DashProfilePage(
    title: 'Tài khoản & Hồ sơ',
    background: 'atrium-corner-portrait.png',
    subtitle: 'Thông tin của bạn, trải nghiệm của bạn.',
    largeHeader: true,
    child: RefreshIndicator(
      onRefresh: _loadProfileData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (_isLoading && _account == null)
            const DashProfileCard(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_account != null)
            DashProfileCard(
              child: Row(
                children: [
                  DashProfileAvatar(
                    url: _account!.avatarUrl,
                    initials: _initials,
                    onEdit: _openEditProfile,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _account!.fullName.isEmpty
                              ? 'Chưa cập nhật họ tên'
                              : _account!.fullName,
                          style: WfDashType.cardTitle,
                        ),
                        const SizedBox(height: 6),
                        Text(_account!.email, style: WfDashType.caption),
                        const SizedBox(height: 4),
                        Text(
                          _account!.phoneNumber?.isNotEmpty == true
                              ? _account!.phoneNumber!
                              : 'Chưa thêm số điện thoại',
                          style: WfDashType.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (_profileError != null) ...[
            const SizedBox(height: 12),
            DashProfileState(
              title: 'Chưa tải được hồ sơ',
              message: _profileError!,
              onRetry: _loadProfileData,
            ),
          ],
          const DashProfileSection('Cá nhân & sở thích'),
          DashProfileCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                DashProfileMenu(
                  icon: Icons.person_outline,
                  title: 'Thông tin cá nhân',
                  subtitle: 'Họ tên, liên hệ và ảnh đại diện',
                  onTap: _openEditProfile,
                ),
                const Divider(height: 1),
                DashProfileMenu(
                  icon: Icons.favorite_border,
                  title: 'Sở thích & phong cách',
                  subtitle: _preferencesSubtitle,
                  onTap: _openEditPreferences,
                ),
                const Divider(height: 1),
                DashProfileMenu(
                  icon: Icons.auto_awesome_outlined,
                  title: 'AI hiểu gì về bạn',
                  subtitle: 'Xem dữ liệu cá nhân hóa đã cung cấp',
                  onTap: _openPersonalizationSummary,
                ),
              ],
            ),
          ),
          if (_preferencesError != null) ...[
            const SizedBox(height: 12),
            DashProfileState(
              title: 'Chưa tải được sở thích',
              message: _preferencesError!,
              onRetry: _loadProfileData,
            ),
          ],
          const DashProfileSection('Tiện ích & cài đặt'),
          DashProfileCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                DashProfileMenu(
                  icon: Icons.map_outlined,
                  title: 'Bản đồ & điều hướng 3D',
                  subtitle: 'Thông tin về hiển thị và điều hướng',
                  onTap: () => _openPreviewSettings(),
                ),
                const Divider(height: 1),
                DashProfileMenu(
                  icon: Icons.notifications_outlined,
                  title: 'Thông báo & khuyến mãi',
                  subtitle: 'Thông tin về khả năng nhận thông báo',
                  onTap: () => _openPreviewSettings(notifications: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextButton.icon(
            style: TextButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              backgroundColor: WfDashColors.dangerBackground,
              foregroundColor: WfDashColors.danger,
              shape: const RoundedRectangleBorder(
                borderRadius: WfDashRadius.all,
              ),
            ),
            onPressed: _loggingOut ? null : _handleLogout,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: Text(_loggingOut ? 'Đang đăng xuất…' : 'Đăng xuất'),
          ),
        ],
      ),
    ),
  );
}
