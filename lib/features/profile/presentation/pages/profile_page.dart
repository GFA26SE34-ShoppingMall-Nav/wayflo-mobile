import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/user_preferences.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/edit_preferences_page.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/personalization_summary_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isLoading = true;
  UserAccount? _account;
  UserPreferences? _preferences;
  bool _personalizationRouteEnabled = true;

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
      if (prefs != null) {
        _personalizationRouteEnabled = prefs.personalizationEnabled;
      }
    });
  }

  Future<void> _openEditProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditProfilePage(account: _account),
      ),
    );
    _loadProfileData();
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

  void _showComingSoon(String title) {
    AppTopNotification.showInfo(context, '$title sẽ khả dụng ở bước tiếp theo.');
  }

  Future<void> _togglePersonalization(bool val) async {
    setState(() => _personalizationRouteEnabled = val);
    final prefs = _preferences ?? UserPreferences.defaultPreferences();
    
    final result = await AppDependencies.updatePreferences(
      routeMode: prefs.routeMode,
      preferredCategories: prefs.preferredCategories,
      personalizationEnabled: val,
      occupation: prefs.occupation,
      visitPurpose: prefs.visitPurpose,
    );

    if (!mounted) return;

    if (result case Success()) {
      AppTopNotification.showInfo(
        context,
        val
            ? 'Đã bật cá nhân hoá chỉ đường'
            : 'Đã tắt cá nhân hoá chỉ đường',
      );
    } else if (result case ResultFailure(:final failure)) {
      AppTopNotification.showError(context, failure.message);
    }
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
              await AppDependencies.tokenStorage.clear();
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF4D4F),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1E293B)),
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        title: const Text(
          'Hồ Sơ Tôi',
          style: TextStyle(
            color: Color(0xFF1E293B),
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF1E293B)),
            onPressed: _loadProfileData,
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Color(0xFF1E293B)),
            onPressed: () => _showComingSoon('Cài đặt hệ thống'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF075BDE),
              child: const Icon(Icons.person_rounded, size: 18, color: Colors.white),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadProfileData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            18,
            8,
            18,
            90 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0F075BDE),
                      blurRadius: 16,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: _isLoading
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    : Row(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 68,
                                height: 68,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF075BDE),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: _account?.avatarUrl != null &&
                                        _account!.avatarUrl!.isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(34),
                                        child: Image.network(
                                          _account!.avatarUrl!,
                                          width: 68,
                                          height: 68,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) => Text(
                                            _initials,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      )
                                    : Text(
                                        _initials,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 14,
                                    color: Color(0xFF075BDE),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _account?.fullName ?? 'Tài khoản WayFlo',
                                  style: const TextStyle(
                                    color: Color(0xFF0F172A),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _account?.email ?? '---',
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.phone_outlined,
                                      size: 13,
                                      color: Color(0xFF64748B),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _account?.phoneNumber ?? 'Chưa cập nhật SĐT',
                                      style: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 12.5,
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

              const SizedBox(height: 16),

              // Quick Stats Bar
              Row(
                children: [
                  _buildStatCard(
                    icon: Icons.bookmark_rounded,
                    iconColor: const Color(0xFF075BDE),
                    bgColor: const Color(0xFFEEF4FF),
                    count: '0',
                    label: 'Địa điểm lưu',
                    onTap: () => _showComingSoon('Địa điểm lưu'),
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    icon: Icons.alt_route_rounded,
                    iconColor: const Color(0xFF0D9488),
                    bgColor: const Color(0xFFCCFBF1),
                    count: '0',
                    label: 'Lộ trình phòng',
                    onTap: () => _showComingSoon('Lộ trình phòng'),
                  ),
                  const SizedBox(width: 10),
                  _buildStatCard(
                    icon: Icons.pie_chart_outline_rounded,
                    iconColor: const Color(0xFF2563EB),
                    bgColor: const Color(0xFFDBEAFE),
                    count: '${_preferences?.preferredCategories.length ?? 0}',
                    label: 'Tín hiệu AI',
                    onTap: _openPersonalizationSummary,
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // CÀI ĐẶT CÁ NHÂN Section Header
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 10),
                child: Text(
                  'CÀI ĐẶT CÁ NHÂN',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),

              // Menu Options Container
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x080F172A),
                      blurRadius: 12,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildMenuItem(
                      icon: Icons.badge_outlined,
                      iconBgColor: const Color(0xFFEEF4FF),
                      iconColor: const Color(0xFF075BDE),
                      title: 'Sửa thông tin cá nhân',
                      subtitle: _account != null
                          ? '${_account!.fullName} • ${_account!.email}'
                          : 'Họ tên, email, điện thoại & địa chỉ',
                      onTap: _openEditProfile,
                    ),
                    const Divider(height: 1, indent: 64, color: Color(0xFFF1F5F9)),
                    _buildMenuItem(
                      icon: Icons.restaurant_outlined,
                      iconBgColor: const Color(0xFFCCFBF1),
                      iconColor: const Color(0xFF0D9488),
                      title: 'Sở thích của tôi',
                      subtitle: _preferences != null
                          ? 'Đã chọn ${_preferences!.preferredCategories.length} danh mục'
                          : 'Quản lý sở thích & cách đi mặc định',
                      badge: Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0D9488),
                          shape: BoxShape.circle,
                        ),
                      ),
                      onTap: _openEditPreferences,
                    ),
                    const Divider(height: 1, indent: 64, color: Color(0xFFF1F5F9)),
                    _buildMenuItem(
                      icon: Icons.auto_awesome_rounded,
                      iconBgColor: const Color(0xFF1E1B4B),
                      iconColor: const Color(0xFF818CF8),
                      title: 'AI hiểu gì về bạn...',
                      subtitle: 'Tín hiệu thói quen học từ các lần ghé mall',
                      badge: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Độ tin cậy 94%',
                          style: TextStyle(
                            color: Color(0xFF4F46E5),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      onTap: _openPersonalizationSummary,
                    ),
                    const Divider(height: 1, indent: 64, color: Color(0xFFF1F5F9)),
                    _buildMenuItem(
                      icon: Icons.center_focus_strong_outlined,
                      iconBgColor: const Color(0xFFF3E8FF),
                      iconColor: const Color(0xFF9333EA),
                      title: 'Cài đặt bản đồ & Thông báo',
                      subtitle: 'Chế độ 3D, âm thanh hướng dẫn, ưu đãi...',
                      onTap: () => _showComingSoon('Cài đặt bản đồ & Thông báo'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Route Personalization Toggle Container
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF4FF),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: Color(0xFF075BDE),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.navigation_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'Cá nhân hoá chỉ đường',
                            style: TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Tự động gợi ý thang cuốn hoặc thang máy',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _personalizationRouteEnabled,
                      activeThumbColor: const Color(0xFF075BDE),
                      onChanged: _togglePersonalization,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // Logout Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _handleLogout,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFECEC),
                    foregroundColor: const Color(0xFFDC2626),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 20),
                  label: const Text(
                    'Đăng xuất tài khoản',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String count,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF1F5F9)),
          ),
          child: Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: bgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(height: 8),
              Text(
                count,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String subtitle,
    Widget? badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      ?badge,
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF94A3B8),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
