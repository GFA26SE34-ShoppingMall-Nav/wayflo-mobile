import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/sky_mobile_page.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_logout_button.dart';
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

    final profileRes = await AppDependencies.getProfile();
    final prefRes = await AppDependencies.getUserPreferences();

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
      _account = acc;
      _preferences = prefs;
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
    if (!await showAppLogoutConfirmation(context) || !mounted) return;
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
    final modeCode = _preferences?.routeMode.toUpperCase() ?? '';
    final mode = (modeCode == 'ELEVATOR' || modeCode == 'ELEVATOR_PREFERRED')
        ? 'Ưu tiên thang máy'
        : modeCode == 'ACCESSIBLE'
        ? 'Lối xe lăn / xe đẩy'
        : (modeCode == 'STAIRS' || modeCode == 'STAIRS_OK')
        ? 'Cầu thang bộ'
        : 'Đường nhanh nhất';

    if (_preferences == null || _preferences!.preferredCategoryNames.isEmpty) {
      return mode;
    }

    final parsedCats = _preferences!.preferredCategoryNames.take(2).join(', ');

    if (parsedCats.isEmpty) return mode;
    return '$parsedCats • $mode';
  }

  @override
  Widget build(BuildContext context) => SkyMobilePage(
    title: 'Tài khoản & Hồ sơ',
    subtitle: 'Quản lý thông tin và tùy chỉnh trải nghiệm',
    largeHeader: true,
    child: RefreshIndicator(
      onRefresh: _loadProfileData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          SkyCard(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : Row(
                    children: [
                      SkyAccountAvatar(
                        url: _account?.avatarUrl,
                        initials: _initials,
                        onEdit: _openEditProfile,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _account?.fullName ?? 'Khách',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              _account?.email ?? 'Chưa cập nhật email',
                              style: const TextStyle(
                                fontSize: 13,
                                color: WfColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              _account?.phoneNumber ?? 'Chưa cập nhật SĐT',
                              style: const TextStyle(
                                fontSize: 13,
                                color: WfColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          const ReferenceSection('Cá nhân & sở thích'),
          SkyCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                SkyMenuRow(
                  icon: Icons.person_outline_rounded,
                  title: 'Sửa thông tin cá nhân',
                  subtitle: 'Cập nhật họ tên, liên hệ và ảnh đại diện',
                  onTap: _openEditProfile,
                ),
                const Divider(height: 1),
                SkyMenuRow(
                  icon: Icons.favorite_border_rounded,
                  title: 'Sở thích & Phong cách',
                  subtitle: _preferencesSubtitle,
                  onTap: _openEditPreferences,
                ),
                const Divider(height: 1),
                SkyMenuRow(
                  icon: Icons.auto_awesome_outlined,
                  title: 'AI hiểu gì về bạn',
                  subtitle: 'Xem các sở thích bạn đã cung cấp',
                  onTap: _openPersonalizationSummary,
                ),
              ],
            ),
          ),
          const ReferenceSection('Tiện ích & cài đặt'),
          SkyCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                SkyMenuRow(
                  icon: Icons.map_outlined,
                  title: 'Cài đặt bản đồ & Điều hướng 3D',
                  subtitle: 'Thông tin về tùy chọn hiển thị và điều hướng',
                  onTap: () => _openPreviewSettings(),
                ),
                const Divider(height: 1),
                SkyMenuRow(
                  icon: Icons.notifications_outlined,
                  title: 'Thông báo & Khuyến mãi toà nhà',
                  subtitle: 'Thông tin về khả năng nhận thông báo',
                  onTap: () => _openPreviewSettings(notifications: true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          AppLogoutButton(loading: _loggingOut, onPressed: _handleLogout),
        ],
      ),
    ),
  );
}
