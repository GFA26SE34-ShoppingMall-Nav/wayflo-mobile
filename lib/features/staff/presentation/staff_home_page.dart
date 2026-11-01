import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/sky_mobile_page.dart';
import 'reference_staff_widgets.dart';
import 'staff_incident_pages.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_source.dart';
import 'staff_password_change_page.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/core/widgets/app_logout_button.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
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
  const StaffHomePage({
    super.key,
    this.source,
    this.mapBuilder,
    this.clock,
    this.incidents,
  });
  final IncidentSource? incidents;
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
  Widget? _incidents;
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
          _incidents = null;
          _shifts = [];
          _pending.clear();
          _pendingError = null;
        }
      });
      // Do not load or expose the assigned workspace until the server clears
      // the mandatory password-change flag.
      if (account.mustChangePassword) {
        setState(() {
          _building = null;
          _map = null;
          _shifts = [];
          _pending.clear();
        });
        return;
      }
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
    setState(() => _tab = 5);
  }

  Future<void> _operations() async {
    if (_building == null) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StaffOperationsPage(
          building: _building!,
          accountId: _account!.id,
          onMap: _openMap,
        ),
      ),
    );
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    if (!await showAppLogoutConfirmation(context, dashboard: true)) {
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
    if (_account?.mustChangePassword == true) {
      return StaffPasswordChangePage(email: _account!.email);
    }
    final building = _building;
    if (_tab == 5 && building != null) {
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
    if (_tab == 1 && building != null && _account != null) {
      _incidents ??= StaffIncidentsPage(
        buildingId: building.id,
        accountId: _account!.id,
        buildingName: building.name,
        source: widget.incidents,
        onMap: _openMap,
      );
    }
    final ready =
        !_loading && building != null && _account?.role == 'BUILDING_STAFF';
    return DashVisitorTheme(
      modern: true,
      child: DashVisitorScaffold(
        // Keep the backdrop tree stable so cached map controllers survive tab switches.
        background: 'atrium-light-landscape.png',
        backgroundColor: WfDashColors.background,
        body: _loading
            ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
            : !ready
            ? _gate()
            : Stack(
                children: [
                  if (_map != null)
                    Offstage(
                      offstage: _tab != 5,
                      child: TickerMode(enabled: _tab == 5, child: _map!),
                    ),
                  if (_incidents != null)
                    Offstage(
                      offstage: _tab != 1,
                      child: TickerMode(enabled: _tab == 1, child: _incidents!),
                    ),
                  if (_tab != 1 && _tab != 5) _page(),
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
        bottomNavigationBar: ready
            ? AppBottomNavigation(
                mapStyle: _tab == 5,
                highlightBackground: false,
                selectedIndex: _tab == 5 ? 0 : _tab,
                onSelected: (index) => setState(() => _tab = index),
                items: const [
                  AppNavItem(
                    Icons.home_outlined,
                    'Tổng quan',
                    activeIcon: Icons.home_rounded,
                  ),
                  AppNavItem(
                    Icons.report_outlined,
                    'Sự cố',
                    activeIcon: Icons.report_rounded,
                  ),
                  AppNavItem(
                    Icons.calendar_month_outlined,
                    'Ca trực',
                    activeIcon: Icons.calendar_month_rounded,
                  ),
                  AppNavItem(Icons.assignment_outlined, 'Bàn giao'),
                  AppNavItem(
                    Icons.person_outline_rounded,
                    'Tôi',
                    activeIcon: Icons.person_rounded,
                  ),
                ],
              )
            : null,
      ),
    );
  }

  Widget _gate() => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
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
    background: switch (_tab) {
      2 => 'soft-waves-portrait.png',
      3 => 'ice-glass-landscape.png',
      4 => 'glass-loop-portrait.png',
      _ => 'atrium-light-landscape.png',
    },
    title: switch (_tab) {
      2 => 'Ca trực',
      3 => 'Bàn giao',
      4 => 'Tài khoản',
      _ => 'Tổng quan',
    },
    subtitle: switch (_tab) {
      2 => 'Lịch làm việc và trạng thái ca của bạn',
      3 => 'Tiếp nhận và theo dõi công việc giữa các ca',
      4 => 'Quản lý thông tin cá nhân',
      _ => 'Xin chào, ${_account!.fullName}',
    },
    action: IconButton(
      tooltip: 'Làm mới',
      onPressed: _refreshing ? null : _load,
      icon: const Icon(Icons.refresh_rounded, color: WfDashColors.primary),
    ),
    child: RefreshIndicator(
      onRefresh: _load,
      color: WfDashColors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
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
    return [
      ReferenceStaffBuilding(
        name: _building!.name,
        imageUrl: _building!.images.firstOrNull ?? _building!.logoUrl,
        onTap: _openMap,
      ),
      const StaffSection('Công việc cần xử lý'),
      StaffOverviewSurface(
        child: StaffOverviewAction(
          title: 'Sự cố trong tòa nhà',
          icon: Icons.report_outlined,
          onTap: () => setState(() => _tab = 1),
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
        const StaffCard(child: Text('Hôm nay chưa có ca trực')),
      for (final shift in today)
        ReferenceShiftCard(
          shift: shift,
          onTap: () => _detail(shift),
          action: shift.canStart || shift.canComplete
              ? SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => _detail(shift),
                    child: Text(
                      shift.canComplete ? 'Xem ca đang trực' : 'Bắt đầu ca',
                    ),
                  ),
                )
              : null,
        ),
      StaffSection(
        'Bàn giao',
        trailing: TextButton(
          onPressed: () => setState(() => _tab = 3),
          child: const Text('Xem lịch sử'),
        ),
      ),
      if (_pendingError != null) StaffNotice(_pendingError!, error: true),
      if (_pending.isEmpty && _pendingError == null)
        StaffOverviewSurface(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.assignment_outlined,
                  color: WfDashColors.primary,
                  size: 28,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Không có bàn giao chờ phản hồi',
                        style: WfDashTextStyle.button(),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        active == null
                            ? 'Tạo bàn giao khi đang trong ca trực.'
                            : 'Bạn có thể tạo biên bản cho ca đang trực.',
                        style: const WfDashTextStyle.body(
                          color: WfDashColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      if (active != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: OutlinedButton.icon(
            onPressed: () => _create(active),
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text('Tạo bàn giao'),
          ),
        ),
      for (final h in _pending)
        ReferenceStaffRow(
          title: 'Bàn giao chờ phản hồi',
          subtitle: h.notes.isEmpty ? 'Mở biên bản để xem chi tiết' : h.notes,
          onTap: () => _handover(
            _shifts.firstWhere((s) => s.id == h.incomingId),
            incoming: true,
          ),
        ),
      const StaffSection('Công cụ vận hành'),
      StaffOverviewSurface(
        child: Column(
          children: [
            StaffOverviewAction(
              title: 'Địa điểm trong tòa nhà',
              icon: Icons.location_on_outlined,
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      BuildingPoiListPage(building: _building!, staff: true),
                ),
              ),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            StaffOverviewAction(
              title: 'Chặn tạm thời',
              icon: Icons.block_outlined,
              onTap: _operations,
            ),
          ],
        ),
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
    if (_shiftFilter == 2) {
      filtered.sort((a, b) => b.start.compareTo(a.start));
    } else {
      int priority(StaffShift s) => s.canComplete
          ? 0
          : s.canStart && s.end.isAfter(_now)
          ? 1
          : 2;
      filtered.sort((a, b) {
        final p = priority(a).compareTo(priority(b));
        return p != 0 ? p : a.start.compareTo(b.start);
      });
    }
    return [
      StaffOverviewSurface(
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: Semantics(
                    selected: _shiftFilter == i,
                    button: true,
                    child: Material(
                      color: _shiftFilter == i
                          ? WfDashColors.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => _shiftFilter = i),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 12,
                            ),
                            child: Center(
                              child: Text(
                                ['Hôm nay', 'Sắp tới', 'Đã xong', 'Tất cả'][i],
                                textAlign: TextAlign.center,
                                style: WfDashTextStyle.button(
                                  color: _shiftFilter == i
                                      ? Colors.white
                                      : WfDashColors.text,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      StaffOverviewSurface(
        child: LayoutBuilder(
          builder: (context, box) {
            final narrow =
                box.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(14) > 18;
            final typeFilter = _shiftTypeFilter();
            final dateFilter = TextButton.icon(
              icon: const Icon(Icons.calendar_today_outlined, size: 20),
              label: Text(_date == null ? 'Lọc ngày' : staffDate(_date!)),
              onPressed: _chooseShiftDate,
            );
            return narrow
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      typeFilter,
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      dateFilter,
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      children: [
                        Expanded(child: typeFilter),
                        const VerticalDivider(
                          width: 1,
                          indent: 12,
                          endIndent: 12,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: dateFilter,
                        ),
                      ],
                    ),
                  );
          },
        ),
      ),
      if (_date != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => setState(() => _date = null),
            child: const Text('Bỏ lọc ngày'),
          ),
        ),
      StaffSection(
        _date != null
            ? 'Ngày ${staffDate(_date!)}'
            : switch (_shiftFilter) {
                0 => 'Hôm nay · ${staffDate(_now)}',
                1 => 'Ca sắp tới',
                2 => 'Ca đã xong',
                _ => 'Lịch ca trực',
              },
        trailing: Text(
          '${filtered.length} ca trực',
          style: const WfDashTextStyle.caption(
            color: WfDashColors.textSecondary,
          ),
        ),
      ),
      if (filtered.isEmpty)
        const VisitorStateCard(
          icon: Icons.event_available_outlined,
          title: 'Chưa có ca phù hợp',
          message:
              'Thử đổi bộ lọc hoặc liên hệ quản lý để kiểm tra lịch phân công.',
        ),
      for (final s in filtered)
        StaffScheduleCard(shift: s, onTap: () => _detail(s)),
    ];
  }

  Future<void> _chooseShiftDate() async {
    final d = await showDatePicker(
      context: context,
      builder: (_, child) => DashVisitorTheme(child: child!),
      initialDate: _date ?? _now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (mounted && d != null) setState(() => _date = d);
  }

  Widget _shiftTypeFilter() => PopupMenuButton<String>(
    tooltip: 'Loại ca',
    initialValue: _type,
    onSelected: (value) => setState(() => _type = value),
    itemBuilder: (_) => [
      for (final item in const [
        ('ALL', 'Tất cả loại ca'),
        ('MORNING', 'Ca sáng'),
        ('AFTERNOON', 'Ca chiều'),
        ('NIGHT', 'Ca đêm'),
        ('FULL_DAY', 'Ca cả ngày'),
      ])
        CheckedPopupMenuItem(
          value: item.$1,
          checked: _type == item.$1,
          child: Text(item.$2),
        ),
    ],
    child: Padding(
      padding: const EdgeInsets.all(WfDashSpace.cardPadding),
      child: Row(
        children: [
          const Icon(Icons.work_history_outlined, color: WfDashColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(switch (_type) {
              'MORNING' => 'Ca sáng',
              'AFTERNOON' => 'Ca chiều',
              'NIGHT' => 'Ca đêm',
              'FULL_DAY' => 'Ca cả ngày',
              _ => 'Tất cả loại ca',
            }),
          ),
          const Icon(Icons.keyboard_arrow_down_rounded),
        ],
      ),
    ),
  );

  List<Widget> _handoverList() => [
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final incoming in [true, false])
          ChoiceChip(
            label: Text(incoming ? 'Bàn giao nhận' : 'Bàn giao gửi'),
            selected: _incoming == incoming,
            selectedColor: WfDashColors.primary,
            checkmarkColor: Colors.white,
            labelStyle: WfDashTextStyle.body(
              color: _incoming == incoming
                  ? Colors.white
                  : WfDashColors.textSecondary,
            ),
            onSelected: (_) => setState(() => _incoming = incoming),
          ),
      ],
    ),
    const SizedBox(height: 16),
    const StaffNotice(
      'Chọn ca làm việc của chính bạn để xem đúng bàn giao nhận và bàn giao gửi.',
    ),
    const StaffSection('Chọn ca để xem bàn giao'),
    const Text(
      'Biên bản theo ca',
      style: WfDashTextStyle.body(color: WfDashColors.textSecondary),
    ),
    if (_shifts.isEmpty)
      const StaffCard(child: Text('Bạn chưa có ca trực để xem bàn giao.')),
    for (final s in _shifts.reversed)
      StaffShiftTile(shift: s, onTap: () => _handover(s)),
    const StaffSection('Tạo biên bản'),
    for (final s in _shifts.where((s) => s.canComplete))
      VisitorPlaceTile(
        title: 'Bàn giao ${s.title.toLowerCase()}',
        showThumbnail: false,
        subtitle: shiftSchedule(s),
        icon: Icons.edit_note_rounded,
        onTap: () => _create(s),
      ),
    if (!_shifts.any((s) => s.canComplete))
      const StaffCard(child: Text('Bắt đầu ca để tạo biên bản bàn giao.')),
  ];
  List<Widget> _profile() => [
    StaffOverviewSurface(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SkyAccountAvatar(url: _account!.avatarUrl, size: 72),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _account!.fullName,
                    style: const WfDashTextStyle.pageTitle(),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    _account!.email,
                    style: const WfDashTextStyle.body(
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const StaffBadge('Nhân viên tòa nhà'),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    const StaffSection('Tòa nhà phụ trách'),
    ReferenceStaffBuilding(
      name: _building!.name,
      imageUrl: _building!.images.firstOrNull ?? _building!.logoUrl,
      onTap: _openMap,
    ),
    const StaffSection('Cài đặt tài khoản'),
    StaffOverviewSurface(
      child: Column(
        children: [
          StaffOverviewAction(
            icon: Icons.manage_accounts_outlined,
            title: 'Thông tin cá nhân',
            subtitle: 'Cập nhật hồ sơ và ảnh đại diện',
            onTap: _edit,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(height: 1),
          ),
          StaffOverviewAction(
            icon: Icons.notifications_outlined,
            title: 'Thông báo',
            subtitle: 'Thông tin về khả năng nhận thông báo',
            onTap: () => Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => VisitorPreviewSettingsPage(
                  notifications: true,
                  onIncidentSelected: (reportId, buildingId) async {
                    if (buildingId != _building?.id || _account == null) {
                      AppTopNotification.showError(
                        context,
                        'Sự cố không thuộc tòa nhà đang được phân công.',
                      );
                      return;
                    }
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => StaffIncidentDetailPage(
                          buildingId: buildingId!,
                          accountId: _account!.id,
                          reportId: reportId,
                          source: widget.incidents ?? AppDependencies.incidents,
                          onMap: _openMap,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 28),
    AppLogoutButton(loading: _loggingOut, onPressed: _logout, showIcon: true),
  ];
}
