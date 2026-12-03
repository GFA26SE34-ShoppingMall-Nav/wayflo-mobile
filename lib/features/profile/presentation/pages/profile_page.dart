import 'package:wayflo_mobile/features/legal/presentation/legal_document_page.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'visitor_password_change_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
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
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'package:wayflo_mobile/features/incidents/presentation/visitor_incident_pages.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoading = true;
  bool _loggingOut = false;
  bool _canChangePassword = false;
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
    final canChangePassword = await AppDependencies.tokenStorage
        .canChangePassword();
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
      _canChangePassword = canChangePassword;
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

  void _openMyReviews() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const VisitorMyReviewsPage()),
    );
  }

  void _openNotificationSettings() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const VisitorPreviewSettingsPage(notifications: true),
      ),
    );
  }

  Future<void> _handleLogout() async {
    if (_loggingOut) return;
    if (!await confirmVisitorAction(
          context,
          title: 'Đăng xuất?',
          message: 'Bạn có thể đăng nhập lại bất cứ lúc nào.',
          confirmLabel: 'Đăng xuất',
          cancelLabel: 'Ở lại',
        ) ||
        !mounted) {
      return;
    }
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
    title: 'Tôi',
    largeHeader: true,
    calm: true,
    child: WayFloRefreshIndicator(
      onRefresh: _loadProfileData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 112),
        children: [
          if (_isLoading && _account == null)
            const DashProfileCard(
              child: Center(child: WayFloLoading(label: 'Đang tải hồ sơ…')),
            )
          else if (_account != null)
            WayFloCard(
              key: const ValueKey('profile-account-card'),
              onTap: _openEditProfile,
              semanticLabel: 'Mở thông tin cá nhân để chỉnh sửa',
              child: Row(
                children: [
                  DashProfileAvatar(
                    url: _account!.avatarUrl,
                    initials: _initials,
                    size: 72,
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
                          style: WayFloTypography.headline,
                        ),
                        const SizedBox(height: 6),
                        Text(_account!.email, style: WayFloTypography.footnote),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            _account!.phoneNumber?.isNotEmpty == true
                                ? _account!.phoneNumber!
                                : 'Thêm số điện thoại',
                            style: WayFloTypography.footnote.copyWith(
                              color: WayFloTokens.brandBlue,
                            ),
                          ),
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
                  compact: true,
                  title: 'Thông tin cá nhân',
                  subtitle: 'Họ tên, liên hệ và ảnh đại diện',
                  onTap: _openEditProfile,
                ),
                const Divider(height: 1, indent: 52),
                DashProfileMenu(
                  icon: Icons.favorite_border,
                  compact: true,
                  title: 'Sở thích của bạn',
                  subtitle: _preferencesSubtitle,
                  onTap: _openEditPreferences,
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
          const SizedBox(height: 12),
          if (_canChangePassword)
            DashProfileCard(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: DashProfileMenu(
                icon: Icons.lock_outline,
                title: 'Đổi mật khẩu',
                subtitle: '',
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const VisitorPasswordChangePage(),
                  ),
                ),
              ),
            ),
          const DashProfileSection('Hoạt động'),
          DashProfileCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                DashProfileMenu(
                  icon: Icons.star_outline_rounded,
                  title: 'Đánh giá của tôi',
                  subtitle: '',
                  onTap: _openMyReviews,
                ),
                const Divider(height: 1, indent: 52),
                DashProfileMenu(
                  icon: Icons.report_outlined,
                  title: 'Báo cáo của tôi',
                  subtitle: '',
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const VisitorIncidentListPage(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const DashProfileSection('Điều khoản và quyền riêng tư'),
          DashProfileCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                DashProfileMenu(
                  icon: Icons.description_outlined,
                  title: 'Điều khoản dịch vụ',
                  subtitle: '',
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const LegalDocumentPage(),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 52),
                DashProfileMenu(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Chính sách quyền riêng tư',
                  subtitle: '',
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const LegalDocumentPage(privacy: true),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const DashProfileSection('Cài đặt'),
          DashProfileCard(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DashProfileMenu(
              icon: Icons.notifications_outlined,
              title: 'Thông báo',
              subtitle: '',
              onTap: _openNotificationSettings,
            ),
          ),
          const SizedBox(height: 24),
          Material(
            color: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: WayFloTokens.radiusCard,
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _loggingOut ? null : _handleLogout,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_loggingOut)
                        const SizedBox.square(
                          dimension: 18,
                          child: WayFloActivityIndicator(radius: 8),
                        )
                      else
                        const Icon(
                          Icons.logout_rounded,
                          size: 18,
                          color: WayFloTokens.destructive,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        _loggingOut ? 'Đang đăng xuất…' : 'Đăng xuất',
                        style: WayFloTypography.body.copyWith(
                          color: WayFloTokens.destructive,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
