import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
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

  void _handleLogout() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất khỏi tài khoản?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await AppDependencies.logout();
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9), // Slate 100
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: Color(0xFF0F172A),
                size: 18,
              ),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
        title: const Text(
          'Tài khoản & Hồ sơ',
          style: TextStyle(
            color: Color(0xFF0F172A), // Slate 900
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.settings_outlined,
                  color: Color(0xFF0F172A),
                  size: 20,
                ),
                onPressed: () => _openPreviewSettings(),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadProfileData,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            40 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. User Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                  ), // Slate 200
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x05000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: _isLoading
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      )
                    : Row(
                        children: [
                          // Avatar with camera overlay badge
                          Stack(
                            children: [
                              Container(
                                width: 68,
                                height: 68,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0xFF2563EB),
                                      Color(0xFF3B82F6),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child:
                                    _account?.avatarUrl != null &&
                                        _account!.avatarUrl!.isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(34),
                                        child: Image.network(
                                          _account!.avatarUrl!,
                                          width: 68,
                                          height: 68,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  Text(
                                                    _initials,
                                                    style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 24,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                        ),
                                      )
                                    : Text(
                                        _initials,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 24,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: _openEditProfile,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                        width: 1.5,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x1A000000),
                                          blurRadius: 4,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.photo_camera_outlined,
                                      size: 14,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          // Info Column
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _account?.fullName ?? 'Khách',
                                  style: const TextStyle(
                                    color: Color(0xFF0F172A),
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _account?.email ??
                                            'Chưa cập nhật email',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF64748B),
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(
                                          0xFFECFDF5,
                                        ), // Emerald 50
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(0xFFA7F3D0),
                                        ), // Emerald 200
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.check_circle_outline_rounded,
                                            size: 12,
                                            color: Color(
                                              0xFF10B981,
                                            ), // Emerald 500
                                          ),
                                          SizedBox(width: 3),
                                          Text(
                                            'Đã xác thực',
                                            style: TextStyle(
                                              color: Color(0xFF10B981),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.phone_outlined,
                                      size: 14,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _account?.phoneNumber ??
                                          'Chưa cập nhật SĐT',
                                      style: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),

              const SizedBox(height: 20),

              // 2. Section 1: CÁ NHÂN & SỞ THÍCH
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'CÁ NHÂN & SỞ THÍCH',
                  style: TextStyle(
                    color: Color(0xFF64748B), // Slate 500
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _buildListTile(
                      title: 'Sửa thông tin cá nhân',
                      subtitle: 'Họ tên, email, số điện thoại, địa chỉ',
                      onTap: _openEditProfile,
                      isFirst: true,
                    ),
                    const Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: Color(0xFFF1F5F9),
                    ),
                    _buildListTile(
                      title: 'Sở thích & Phong cách',
                      subtitle: _preferencesSubtitle,
                      onTap: _openEditPreferences,
                    ),
                    const Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: Color(0xFFF1F5F9),
                    ),
                    _buildListTile(
                      title: 'AI hiểu gì về bạn',
                      subtitle: '5 tín hiệu thói quen cá nhân hoá',
                      onTap: _openPersonalizationSummary,
                      isLast: true,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 3. Section 2: TIỆN ÍCH & CÀI ĐẶT
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  'TIỆN ÍCH & CÀI ĐẶT',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _buildListTile(
                      title: 'Cài đặt bản đồ & Điều hướng 3D',
                      subtitle: 'Chế độ 3D, âm thanh giọng nói, ưu đãi',
                      onTap: () => _openPreviewSettings(),
                      isFirst: true,
                    ),
                    const Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: Color(0xFFF1F5F9),
                    ),
                    _buildListTile(
                      title: 'Thông báo & Khuyến mãi toà nhà',
                      subtitle: 'Nhận tin ưu đãi khi đến gần shop',
                      onTap: () => _openPreviewSettings(notifications: true),
                      isLast: true,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 4. Logout Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: TextButton.icon(
                  onPressed: _handleLogout,
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFFEF2F2), // Red 50
                    foregroundColor: const Color(0xFFEF4444), // Red 500
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Color(0xFFFEE2E2)),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 20),
                  label: const Text(
                    'Đăng xuất tài khoản',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListTile({
    IconData? icon,
    Color? iconBgColor,
    Color? iconColor,
    String? title,
    Widget? titleWidget,
    required String subtitle,
    required VoidCallback onTap,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(isFirst ? 20 : 0),
          bottom: Radius.circular(isLast ? 20 : 0),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              if (icon != null && iconBgColor != null && iconColor != null) ...[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleWidget ??
                        Text(
                          title ?? '',
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFFCBD5E1),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
