import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/core/widgets/app_logout_button.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:wayflo_mobile/features/staff/data/staff_source.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_shift_pages.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_widgets.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_operations_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';

class StaffHomePage extends StatefulWidget {
  const StaffHomePage({super.key, this.source, this.mapBuilder, this.clock});
  final StaffSource? source;
  final Widget Function(BuildingModel building)? mapBuilder;
  final DateTime Function()? clock;
  @override
  State<StaffHomePage> createState() => _StaffHomePageState();
}

class _StaffHomePageState extends State<StaffHomePage> {
  late final StaffSource _source =
      widget.source ?? ApiStaffSource(AppDependencies.dioClient.dio);
  UserAccount? _account;
  BuildingModel? _building;
  List<StaffShift> _shifts = [];
  final _pending = <StaffHandover>[];
  bool _loading = true, _refreshing = false, _loggingOut = false;
  String? _error, _pendingError;
  int _tab = 0, _shiftFilter = 0;
  bool _incoming = true;
  String _type = 'ALL';
  DateTime? _date;
  Widget? _map;
  DateTime get _now => widget.clock?.call() ?? DateTime.now();
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _error = null;
    });
    try {
      final account = await _source.account();
      if (account.role != 'BUILDING_STAFF') {
        throw const StaffApiException(
          'Tài khoản không phải Building Staff. Vui lòng đăng nhập bằng tài khoản nhân viên.',
        );
      }
      if (!mounted) return;
      setState(() {
        _account = account;
        if (_building?.id != account.buildingId) {
          _building = null;
          _map = null;
          _shifts = [];
          _pending.clear();
          _pendingError = null;
        }
      });
      if (account.buildingId == null || account.buildingId!.isEmpty) {
        setState(() {
          _building = null;
          _shifts = [];
          _map = null;
          _pending.clear();
        });
        return;
      }
      final building = await _source.building(account.buildingId!);
      if (building.id != account.buildingId || account.id.isEmpty) {
        throw const StaffApiException(
          'Thông tin phân công không hợp lệ. Liên hệ quản lý.',
        );
      }
      final shifts = await _source.shifts(building.id, staffId: account.id);
      if (!mounted) return;
      setState(() {
        if (_building?.id != building.id) _map = null;
        _building = building;
        _shifts = shifts
            .where(
              (s) => s.staffId == account.id && s.buildingId == building.id,
            )
            .toList();
      });
      // Only today's relevant incoming handovers on the dashboard, bounded concurrency.
      final today = _shifts
          .where((s) => s.isToday(_now) && (s.canStart || s.canComplete))
          .toList();
      final pending = <StaffHandover>[];
      String? pendingError;
      for (var i = 0; i < today.length; i += 4) {
        await Future.wait(
          today.skip(i).take(4).map((s) async {
            try {
              final h = await _source.handover(s.id, incoming: true);
              if (h?.status == 'PENDING') pending.add(h!);
            } catch (e) {
              pendingError = staffError(e);
            }
          }),
        );
      }
      if (mounted) {
        setState(() {
          _pending
            ..clear()
            ..addAll(pending);
          _pendingError = pendingError;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = staffError(e));
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _refreshing = false;
        });
      }
    }
  }

  Future<void> _detail(StaffShift shift) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StaffShiftDetailPage(
          shift: shift,
          buildingName: _building!.name,
          source: _source,
          accountId: _account!.id,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _handover(StaffShift shift, {bool? incoming}) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StaffHandoverPage(
          shift: shift,
          incoming: incoming ?? _incoming,
          source: _source,
          buildingName: _building!.name,
        ),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _create(StaffShift shift) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StaffCreateHandoverPage(
          shift: shift,
          source: _source,
          buildingName: _building!.name,
        ),
      ),
    );
    if (mounted) await _load();
  }

  void _openMap() {
    setState(() => _tab = 1);
  }

  Future<void> _operations() async {
    if (_building == null) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            StaffOperationsPage(
              building: _building!,
              accountId: _account!.id,
              onMap: _openMap,
            ),
      ),
    );
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    if (!await showAppLogoutConfirmation(context)) {
      return;
    }
    if (!mounted) return;
    setState(() => _loggingOut = true);
    try {
      await AppDependencies.logout();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute<void>(builder: (_) => const LoginPage()),
          (_) => false,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Chưa đăng xuất được. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  Future<void> _edit() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => EditProfilePage(account: _account)),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final building = _building;
    if (_tab == 1 && building != null) {
      _map ??=
          widget.mapBuilder?.call(building) ??
          Building3DPage(
            building: building,
            enableStaffTools: true,
            defaultRouteMode: RouteMode.fastest,
            onStaffOperations: _operations,
            onBack: () => setState(() => _tab = 0),
          );
    }
    final ready =
        !_loading && building != null && _account?.role == 'BUILDING_STAFF';
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _loading
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
          : !ready
          ? _gate()
          : Stack(
              children: [
                if (_map != null)
                  Offstage(
                    offstage: _tab != 1,
                    child: TickerMode(enabled: _tab == 1, child: _map!),
                  ),
                if (_tab != 1) _page(),
                if (_refreshing)
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: SafeArea(
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: AppBottomNavigation(
        selectedIndex: _tab,
        onSelected: (index) => setState(() => _tab = index),
        items: const [
          AppNavItem(
            Icons.dashboard_outlined,
            'Tổng quan',
            activeIcon: Icons.dashboard_rounded,
          ),
          AppNavItem(
            Icons.map_outlined,
            'Bản đồ',
            activeIcon: Icons.map_rounded,
          ),
          AppNavItem(Icons.schedule_outlined, 'Ca trực'),
          AppNavItem(Icons.assignment_outlined, 'Bàn giao'),
          AppNavItem(
            Icons.person_outline_rounded,
            'Tôi',
            activeIcon: Icons.person_rounded,
          ),
        ],
      ),
    );
  }

  Widget _gate() => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 40),
          VisitorStateCard(
            icon: _error != null
                ? Icons.wifi_off_rounded
                : Icons.apartment_rounded,
            title: _error != null
                ? 'Chưa mở được không gian Staff'
                : 'Chưa được gán tòa nhà',
            message:
                _error ??
                'Liên hệ quản lý hoặc chủ tòa nhà để được phân công. App không tự chọn một tòa nhà khác.',
            action: _refreshing ? 'Đang kiểm tra…' : 'Thử lại',
            onAction: _refreshing ? null : _load,
          ),
          const SizedBox(height: 16),
          if (_account != null) Text(_account!.email),
          TextButton(
            onPressed: _loggingOut ? null : _logout,
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    ),
  );
  Widget _page() => VisitorPage(
    title: switch (_tab) {
      2 => 'Ca trực',
      3 => 'Bàn giao',
      4 => 'Tài khoản',
      _ => 'Tổng quan',
    },
    subtitle: switch (_tab) {
      2 => 'Lịch làm việc và trạng thái ca của bạn',
      3 => 'Tiếp nhận và theo dõi công việc giữa các ca',
      4 => 'Building Staff · ${_building!.name}',
      _ => 'Xin chào, ${_account!.fullName}',
    },
    action: IconButton(
      tooltip: 'Làm mới',
      onPressed: _refreshing ? null : _load,
      icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
    ),
    child: RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              StaffNotice(_error!, error: true),
              const SizedBox(height: 12),
            ],
            ...switch (_tab) {
              2 => _shiftList(),
              3 => _handoverList(),
              4 => _profile(),
              _ => _overview(),
            },
          ],
        ),
      ),
    ),
  );
  List<Widget> _overview() {
    final today = _shifts.where((s) => s.isToday(_now)).toList();
    final active = _shifts.where((s) => s.canComplete).firstOrNull;
    final next = today.where((s) => s.canStart).firstOrNull;
    return [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.apartment_rounded, color: Colors.white, size: 32),
            const SizedBox(height: 14),
            const Text(
              'TÒA NHÀ PHỤ TRÁCH',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _building!.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _building!.address,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
      StaffSection(
        'Ca trực hôm nay',
        trailing: TextButton(
          onPressed: () => setState(() => _tab = 2),
          child: const Text('Xem tất cả'),
        ),
      ),
      if (today.isEmpty)
        const StaffCard(child: Text('Hôm nay bạn chưa được xếp ca.')),
      for (final s in today) StaffShiftTile(shift: s, onTap: () => _detail(s)),
      const StaffSection('Thao tác nhanh'),
      VisitorPlaceTile(
        title: active != null ? 'Xem ca đang trực' : 'Bắt đầu ca',
        subtitle: active != null
            ? shiftSchedule(active)
            : next != null
            ? shiftSchedule(next)
            : 'Chưa có ca hôm nay để bắt đầu',
        icon: Icons.play_circle_outline,
        onTap: () => active != null
            ? _detail(active)
            : next != null
            ? _detail(next)
            : setState(() => _tab = 2),
      ),
      VisitorPlaceTile(
        title: 'Mở bản đồ tòa nhà',
        subtitle: 'Chọn tầng, tìm POI và chỉ đường',
        icon: Icons.view_in_ar_rounded,
        onTap: _openMap,
      ),
      VisitorPlaceTile(
        title: 'Tạo bàn giao',
        subtitle: active != null
            ? 'Ghi lại công việc cho ca tiếp nhận'
            : 'Cần một ca đang trực',
        icon: Icons.assignment_outlined,
        onTap: () =>
            active != null ? _create(active) : setState(() => _tab = 2),
      ),
      const StaffSection('Bàn giao cần phản hồi'),
      if (_pendingError != null) StaffNotice(_pendingError!, error: true),
      if (_pending.isEmpty && _pendingError == null)
        const StaffCard(
          child: Text('Không có bàn giao chờ phản hồi cho ca hôm nay.'),
        ),
      for (final h in _pending)
        VisitorPlaceTile(
          title: 'Bàn giao chờ phản hồi',
          subtitle: h.notes.isEmpty ? 'Mở biên bản để xem chi tiết' : h.notes,
          icon: Icons.move_to_inbox_outlined,
          onTap: () => _handover(
            _shifts.firstWhere((s) => s.id == h.incomingId),
            incoming: true,
          ),
        ),
      const StaffSection('Vận hành tòa nhà'),
      VisitorPlaceTile(
        title: 'Quản lý POI',
        subtitle: 'Xem địa điểm và trạng thái trong tòa nhà',
        icon: Icons.storefront_outlined,
        onTap: () => Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) =>
                BuildingPoiListPage(building: _building!, staff: true),
          ),
        ),
      ),
      VisitorPlaceTile(
        title: 'Sự cố & khu vực bị chặn',
        subtitle: 'Bản demo · Chưa có API vận hành',
        icon: Icons.report_problem_outlined,
        onTap: _operations,
      ),
    ];
  }

  List<Widget> _shiftList() {
    final filtered = _shifts.where((s) {
      final group = switch (_shiftFilter) {
        0 => s.isToday(_now),
        1 => s.canStart && s.end.isAfter(_now),
        2 => s.status == 'COMPLETED',
        _ => true,
      };
      return group &&
          (_type == 'ALL' || s.type == _type) &&
          (_date == null || s.isToday(_date!));
    }).toList();
    if (_shiftFilter == 2) filtered.sort((a, b) => b.start.compareTo(a.start));
    return [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < 4; i++)
            ChoiceChip(
              label: Text(['Hôm nay', 'Sắp tới', 'Hoàn thành', 'Tất cả'][i]),
              selected: _shiftFilter == i,
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                color: _shiftFilter == i
                    ? Colors.white
                    : AppColors.textSecondary,
              ),
              checkmarkColor: Colors.white,
              onSelected: (_) => setState(() => _shiftFilter = i),
            ),
        ],
      ),
      const SizedBox(height: 16),
      DropdownButtonFormField<String>(
        initialValue: _type,
        isExpanded: true,
        decoration: staffInput('Loại ca'),
        items: const [
          DropdownMenuItem(value: 'ALL', child: Text('Tất cả loại ca')),
          DropdownMenuItem(value: 'MORNING', child: Text('Ca sáng')),
          DropdownMenuItem(value: 'AFTERNOON', child: Text('Ca chiều')),
          DropdownMenuItem(value: 'NIGHT', child: Text('Ca đêm')),
          DropdownMenuItem(value: 'FULL_DAY', child: Text('Ca cả ngày')),
        ],
        onChanged: (v) => setState(() => _type = v!),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(_date == null ? 'Lọc ngày' : staffDate(_date!)),
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date ?? _now,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (mounted && d != null) setState(() => _date = d);
            },
          ),
          if (_date != null)
            TextButton(
              onPressed: () => setState(() => _date = null),
              child: const Text('Bỏ lọc ngày'),
            ),
        ],
      ),
      StaffSection('${filtered.length} ca trực'),
      if (filtered.isEmpty)
        const VisitorStateCard(
          icon: Icons.event_available_outlined,
          title: 'Chưa có ca phù hợp',
          message:
              'Thử đổi bộ lọc hoặc liên hệ quản lý để kiểm tra lịch phân công.',
        ),
      for (final s in filtered)
        StaffShiftTile(shift: s, onTap: () => _detail(s)),
    ];
  }

  List<Widget> _handoverList() => [
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final incoming in [true, false])
          ChoiceChip(
            label: Text(incoming ? 'Bàn giao nhận' : 'Bàn giao gửi'),
            selected: _incoming == incoming,
            selectedColor: AppColors.primary,
            checkmarkColor: Colors.white,
            labelStyle: TextStyle(
              color: _incoming == incoming
                  ? Colors.white
                  : AppColors.textSecondary,
            ),
            onSelected: (_) => setState(() => _incoming = incoming),
          ),
      ],
    ),
    const SizedBox(height: 16),
    const StaffNotice(
      'Chọn ca của bạn để xem biên bản. Bàn giao được lấy theo từng ca, không dùng API dành riêng cho quản lý.',
    ),
    const StaffSection('Chọn ca để xem bàn giao'),
    if (_shifts.isEmpty)
      const StaffCard(child: Text('Bạn chưa có ca trực để xem bàn giao.')),
    for (final s in _shifts.reversed)
      StaffShiftTile(shift: s, onTap: () => _handover(s)),
    const StaffSection('Tạo biên bản'),
    for (final s in _shifts.where((s) => s.canComplete))
      VisitorPlaceTile(
        title: 'Bàn giao ${s.title.toLowerCase()}',
        subtitle: shiftSchedule(s),
        icon: Icons.edit_note_rounded,
        onTap: () => _create(s),
      ),
    if (!_shifts.any((s) => s.canComplete))
      const StaffCard(child: Text('Bắt đầu ca để tạo biên bản bàn giao.')),
  ];
  List<Widget> _profile() => [
    StaffCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: AppColors.surfaceSoft,
            child: _account!.avatarUrl?.isNotEmpty == true
                ? ClipOval(
                    child: Image.network(
                      _account!.avatarUrl!,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (_, e, s) => const Icon(
                        Icons.person_outline,
                        color: AppColors.primary,
                      ),
                    ),
                  )
                : const Icon(
                    Icons.person_outline,
                    color: AppColors.primary,
                    size: 32,
                  ),
          ),
          const SizedBox(height: 14),
          Text(
            _account!.fullName,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            _account!.email,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          const StaffBadge('Building Staff'),
        ],
      ),
    ),
    const StaffSection('Tài khoản & phân công'),
    VisitorPlaceTile(
      title: 'Thông tin cá nhân',
      subtitle: 'Sửa hồ sơ, thay hoặc xóa ảnh đại diện',
      icon: Icons.manage_accounts_outlined,
      onTap: _edit,
    ),
    StaffCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tòa nhà được phân công',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(_building!.name),
          const SizedBox(height: 4),
          Text(
            _building!.address,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    ),
    const StaffSection('Cài đặt'),
    VisitorPlaceTile(
      title: 'Thông báo',
      subtitle: 'Bản demo · Chưa có API thông báo',
      icon: Icons.notifications_outlined,
      onTap: () => Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => const VisitorPreviewSettingsPage(notifications: true),
        ),
      ),
    ),
    const SizedBox(height: 16),
    AppLogoutButton(loading: _loggingOut, onPressed: _logout),
  ];
}
