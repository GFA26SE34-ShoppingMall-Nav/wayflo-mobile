import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';
import 'reference_staff_widgets.dart';
import 'staff_widgets.dart';

const incidentCategories = {
  'CLEANLINESS': 'Vệ sinh',
  'FACILITY_BROKEN': 'Thiết bị hỏng',
  'SAFETY': 'An toàn',
  'MAP_WRONG': 'Bản đồ sai',
  'LOST_AND_FOUND': 'Đồ thất lạc',
  'OTHER': 'Khác',
};
String incidentStatus(Object? status) => switch (status) {
  'SUBMITTED' => 'Chờ tiếp nhận',
  'IN_PROGRESS' => 'Đang xử lý',
  'RESOLVED' => 'Đã xử lý',
  'REJECTED' => 'Đã từ chối',
  'CANCELLED' => 'Đã hủy',
  _ => 'Chưa xác định',
};
String incidentError(Object e) =>
    e is AppException ? e.message : 'Chưa tải được dữ liệu. Vui lòng thử lại.';
Color incidentStatusColor(Object? status) => switch (status) {
  'REJECTED' => WfDashColors.danger,
  'RESOLVED' => WfDashColors.success,
  'CANCELLED' => WfDashColors.textSecondary,
  _ => WfDashColors.primary,
};
Map<String, dynamic> incidentMap(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : {};
String incidentLocation(Map<String, dynamic> report) {
  final l = incidentMap(report['location']);
  final parts = [
    l['poiName'],
    l['floorName'],
    l['note'],
  ].whereType<String>().where((v) => v.trim().isNotEmpty);
  return parts.isEmpty ? 'Vị trí trong tòa nhà' : parts.join(' · ');
}

String incidentTime(Object? raw) {
  final d = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
  return d == null ? '' : '${staffTime(d)} · ${staffDate(d)}';
}

String incidentSummaryLocation(Map<String, dynamic> report) {
  final l = incidentMap(report['location']);
  final parts = [
    l['poiName'],
    l['floorName'],
  ].whereType<String>().where((s) => s.trim().isNotEmpty).toList();
  return parts.isEmpty ? incidentLocation(report) : parts.join(' · ');
}

class _IncidentFilter extends StatelessWidget {
  const _IncidentFilter({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.statusColors = false,
  });
  final String label;
  final String? value;
  final Map<String, String> options;
  final ValueChanged<String?> onChanged;
  final bool statusColors;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        style: const WfDashTextStyle.body(color: WfDashColors.textSecondary),
      ),
      const SizedBox(height: 8),
      StaffOverviewSurface(
        child: PopupMenuButton<String>(
          tooltip: label,
          initialValue: value ?? 'ALL',
          onSelected: (v) => onChanged(v == 'ALL' ? null : v),
          itemBuilder: (_) => [
            for (final e in options.entries)
              CheckedPopupMenuItem<String>(
                value: e.key,
                checked: (value ?? 'ALL') == e.key,
                child: Text(
                  e.value,
                  style: WfDashTextStyle.body(
                    color: statusColors && e.key != 'ALL'
                        ? incidentStatusColor(e.key)
                        : WfDashColors.text,
                  ),
                ),
              ),
          ],
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(
                  Icons.filter_alt_outlined,
                  color: WfDashColors.textSecondary,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    options[value ?? 'ALL'] ?? '',
                    style: WfDashTextStyle.button(
                      color: statusColors && value != null
                          ? incidentStatusColor(value)
                          : WfDashColors.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: WfDashColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class StaffIncidentsPage extends StatefulWidget {
  const StaffIncidentsPage({
    super.key,
    required this.buildingId,
    required this.accountId,
    required this.buildingName,
    required this.onMap,
    this.source,
  });
  final String buildingId, accountId, buildingName;
  final VoidCallback onMap;
  final IncidentSource? source;
  @override
  State<StaffIncidentsPage> createState() => _StaffIncidentsPageState();
}

class _StaffIncidentsPageState extends State<StaffIncidentsPage> {
  late final source =
      widget.source ?? ApiIncidentSource(AppDependencies.dioClient.dio);
  final scroll = ScrollController();
  List<Map<String, dynamic>> items = [];
  int tab = 0, page = 0, generation = 0;
  String? category, status, error;
  bool loading = false, more = false;
  @override
  void initState() {
    super.initState();
    scroll.addListener(() {
      if (scroll.position.extentAfter < 250 &&
          more &&
          !loading &&
          error == null) {
        load(next: true);
      }
    });
    load();
  }

  @override
  void dispose() {
    generation++;
    scroll.dispose();
    super.dispose();
  }

  Future<void> load({bool next = false}) async {
    if (next && loading) return;
    final gen = ++generation;
    final requestedPage = next ? page + 1 : 0;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await source.staffReports(
        widget.buildingId,
        mine: tab == 1,
        status: tab == 0
            ? 'SUBMITTED'
            : tab == 1
            ? 'IN_PROGRESS'
            : status,
        category: category,
        page: requestedPage,
        size: 20,
      );
      if (!mounted || gen != generation) return;
      setState(() {
        items = {
          for (final r in [if (next) ...items, ...result])
            r['incidentReportId']: r,
        }.values.toList();
        page = requestedPage;
        more = result.length == 20;
      });
    } catch (e) {
      if (mounted && gen == generation) {
        setState(() => error = incidentError(e));
      }
    } finally {
      if (mounted && gen == generation) setState(() => loading = false);
    }
  }

  void change(VoidCallback update) {
    setState(() {
      update();
      items = [];
      more = false;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    load();
  }

  Future<void> open(Map<String, dynamic> r) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => StaffIncidentDetailPage(
          buildingId: widget.buildingId,
          accountId: widget.accountId,
          reportId: r['incidentReportId'].toString(),
          source: source,
          onMap: widget.onMap,
        ),
      ),
    );
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: VisitorPage(
      title: 'Sự cố',
      subtitle: widget.buildingName,
      background: 'atrium-light-landscape.png',
      action: IconButton(
        tooltip: 'Làm mới sự cố',
        onPressed: loading ? null : () => load(),
        icon: const Icon(Icons.refresh_rounded, color: WfDashColors.primary),
      ),
      child: RefreshIndicator(
        onRefresh: () => load(),
        child: ListView(
          controller: scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            StaffOverviewSurface(
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Expanded(
                        child: Semantics(
                          selected: tab == i,
                          button: true,
                          child: Material(
                            color: tab == i
                                ? WfDashColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => change(() => tab = i),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 12,
                                  ),
                                  child: Center(
                                    child: Text(
                                      [
                                        'Chờ tiếp nhận',
                                        'Việc của tôi',
                                        'Tất cả',
                                      ][i],
                                      textAlign: TextAlign.center,
                                      style: WfDashTextStyle.button(
                                        color: tab == i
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
            const SizedBox(height: 20),
            _IncidentFilter(
              label: 'Loại sự cố',
              value: category,
              options: const {
                'ALL': 'Tất cả loại sự cố',
                ...incidentCategories,
              },
              onChanged: (v) => change(() => category = v),
            ),
            if (tab == 2) ...[
              const SizedBox(height: 12),
              _IncidentFilter(
                label: 'Trạng thái',
                statusColors: true,
                value: status,
                options: {
                  'ALL': 'Tất cả trạng thái',
                  for (final s in [
                    'SUBMITTED',
                    'IN_PROGRESS',
                    'RESOLVED',
                    'REJECTED',
                    'CANCELLED',
                  ])
                    s: incidentStatus(s),
                },
                onChanged: (v) => change(() => status = v),
              ),
            ],
            const SizedBox(height: 16),
            if (loading) const LinearProgressIndicator(minHeight: 2),
            if (error != null) ...[
              StaffNotice(error!, error: true),
              TextButton(
                onPressed: () => load(next: items.isNotEmpty),
                child: const Text('Thử lại'),
              ),
            ],
            if (!loading && error == null && items.isEmpty)
              const StaffCard(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    children: [
                      Icon(
                        Icons.task_alt_rounded,
                        size: 32,
                        color: Colors.blue,
                      ),
                      SizedBox(height: 10),
                      Text('Chưa có sự cố trong danh sách này'),
                      SizedBox(height: 6),
                      Text('Thử đổi bộ lọc hoặc kéo xuống để làm mới.'),
                    ],
                  ),
                ),
              ),
            for (final r in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: StaffOverviewSurface(
                  onTap: () => open(r),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Text(
                              incidentCategories[r['category']] ?? 'Sự cố',
                              style: const WfDashTextStyle.cardTitle(
                                color: WfDashColors.text,
                              ),
                            ),
                            StaffBadge(
                              incidentStatus(r['status']),
                              color: incidentStatusColor(r['status']),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          r['description']?.toString() ?? '',
                          style: const WfDashTextStyle.body(
                            color: WfDashColors.text,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 18,
                              color: WfDashColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                incidentSummaryLocation(r),
                                style: const WfDashTextStyle.body(
                                  color: WfDashColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          incidentTime(r['createdAt']),
                          style: const WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const SizedBox(
                          height: 44,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Flexible(
                                child: Text(
                                  'Xem chi tiết',
                                  style: WfDashTextStyle.button(
                                    color: WfDashColors.primary,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: WfDashColors.primary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (more && !loading)
              TextButton(
                onPressed: () => load(next: true),
                child: const Text('Xem thêm sự cố'),
              ),
          ],
        ),
      ),
    ),
  );
}

class StaffIncidentDetailPage extends StatefulWidget {
  const StaffIncidentDetailPage({
    super.key,
    required this.buildingId,
    required this.accountId,
    required this.reportId,
    required this.source,
    required this.onMap,
  });
  final String buildingId, accountId, reportId;
  final IncidentSource source;
  final VoidCallback onMap;
  @override
  State<StaffIncidentDetailPage> createState() =>
      _StaffIncidentDetailPageState();
}

class _StaffIncidentDetailPageState extends State<StaffIncidentDetailPage> {
  Map<String, dynamic>? report;
  bool loading = true, busy = false, changed = false;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await widget.source.staffDetail(
        widget.buildingId,
        widget.reportId,
      );
      if (mounted) {
        setState(() {
          report = r;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = incidentError(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> accept() async {
    if (busy ||
        !await staffConfirm(
          context,
          'Nhận xử lý sự cố?',
          'Sự cố này sẽ được giao cho bạn.',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => busy = true);
    try {
      final r = await widget.source.accept(widget.buildingId, widget.reportId);
      if (mounted) {
        setState(() {
          report = r;
          changed = true;
          error = null;
        });
      }
    } catch (e) {
      await load();
      if (mounted) setState(() => error = incidentError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> resolve() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => StaffResolveIncidentPage(
          source: widget.source,
          buildingId: widget.buildingId,
          reportId: widget.reportId,
        ),
      ),
    );
    if (!mounted) return;
    if (result != null) {
      setState(() {
        report = result;
        changed = true;
        error = null;
      });
    } else {
      await load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = report;
    final mine = incidentMap(r?['assignee'])['accountId'] == widget.accountId;
    return PopScope(
      canPop: !busy,
      child: StaffScaffold(
        title: 'Chi tiết sự cố',
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (loading) const Center(child: CircularProgressIndicator()),
              if (error != null) ...[
                StaffNotice(error!, error: true),
                TextButton(
                  onPressed: load,
                  child: const Text('Tải lại chi tiết'),
                ),
              ],
              if (r != null) ...[
                StaffOverviewSurface(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StaffBadge(
                          incidentStatus(r['status']),
                          color: incidentStatusColor(r['status']),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          incidentCategories[r['category']] ?? 'Sự cố',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(r['description']?.toString() ?? ''),
                        const Divider(height: 28),
                        Text(incidentLocation(r)),
                        TextButton.icon(
                          onPressed: busy
                              ? null
                              : () {
                                  Navigator.pop(context, changed);
                                  widget.onMap();
                                },
                          icon: const Icon(Icons.map_outlined),
                          label: const Text('Xem bản đồ tòa nhà'),
                        ),
                        Text(
                          'Người gửi: ${incidentMap(r['reporter'])['fullName'] ?? 'Chưa có thông tin'}',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Người xử lý: ${incidentMap(r['assignee'])['fullName'] ?? 'Chưa có người nhận'}',
                        ),
                        const SizedBox(height: 8),
                        Text('Gửi lúc: ${incidentTime(r['createdAt'])}'),
                      ],
                    ),
                  ),
                ),
                if (r['photoUrls'] is List &&
                    (r['photoUrls'] as List).isNotEmpty) ...[
                  const StaffSection('Ảnh hiện trường'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final url
                          in (r['photoUrls'] as List).whereType<String>())
                        GestureDetector(
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (ctx) => Dialog(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: InteractiveViewer(
                                      child: Image.network(
                                        url,
                                        errorBuilder: (_, e, s) =>
                                            const Padding(
                                              padding: EdgeInsets.all(24),
                                              child: Text('Không tải được ảnh'),
                                            ),
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Đóng'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              url,
                              width: 96,
                              height: 96,
                              fit: BoxFit.cover,
                              errorBuilder: (_, e, s) => const SizedBox(
                                width: 96,
                                height: 96,
                                child: Icon(Icons.broken_image_outlined),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (r['resolutionNote']?.toString().isNotEmpty == true) ...[
                  const StaffSection('Kết quả xử lý'),
                  StaffOverviewSurface(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(r['resolutionNote'].toString()),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                if (r['status'] == 'SUBMITTED')
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: busy ? null : accept,
                      child: Text(busy ? 'Đang nhận…' : 'Nhận xử lý'),
                    ),
                  ),
                if (r['status'] == 'IN_PROGRESS' && mine)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: busy ? null : resolve,
                      child: const Text('Hoàn tất xử lý'),
                    ),
                  ),
                if (r['status'] == 'IN_PROGRESS' && !mine)
                  const StaffNotice(
                    'Sự cố đang được người khác xử lý. Bạn chỉ có quyền xem.',
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class StaffResolveIncidentPage extends StatefulWidget {
  const StaffResolveIncidentPage({
    super.key,
    required this.source,
    required this.buildingId,
    required this.reportId,
  });
  final IncidentSource source;
  final String buildingId, reportId;
  @override
  State<StaffResolveIncidentPage> createState() =>
      _StaffResolveIncidentPageState();
}

class _StaffResolveIncidentPageState extends State<StaffResolveIncidentPage> {
  final form = GlobalKey<FormState>();
  final note = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    if (!await staffConfirm(
      context,
      'Hoàn tất sự cố?',
      'Kết quả xử lý này sẽ được gửi tới người báo cáo.',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => busy = true);
    try {
      final result = await widget.source.resolve(
        widget.buildingId,
        widget.reportId,
        note: note.text.trim(),
      );
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) setState(() => error = incidentError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: StaffScaffold(
      title: 'Hoàn tất xử lý',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const StaffNotice(
                'Mô tả công việc đã thực hiện. Người báo cáo sẽ đọc được nội dung này.',
              ),
              const SizedBox(height: 16),
              StaffOverviewSurface(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextFormField(
                    controller: note,
                    enabled: !busy,
                    minLines: 5,
                    maxLines: 8,
                    maxLength: 1000,
                    decoration: const InputDecoration(
                      labelText: 'Kết quả xử lý',
                      hintText: 'Ví dụ: Đã lau khô sàn và đặt biển cảnh báo.',
                      alignLabelWithHint: true,
                      border: InputBorder.none,
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true)
                        ? 'Vui lòng nhập kết quả xử lý.'
                        : null,
                  ),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                StaffNotice(error!, error: true),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: busy ? null : submit,
                child: Text(busy ? 'Đang lưu…' : 'Xác nhận hoàn tất'),
              ),
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('Quay lại'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
