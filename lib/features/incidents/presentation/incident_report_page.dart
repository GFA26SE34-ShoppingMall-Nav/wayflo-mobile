import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:wayflo_mobile/features/incidents/presentation/visitor_incident_pages.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_source.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_location.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_map_remote_data_source.dart';
import 'incident_location_picker_page.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart'
    show catalogFloorLabel;

typedef IncidentPhotoPicker = Future<List<XFile>> Function(ImageSource source);
typedef IncidentReportSender = Future<void> Function(IncidentReportDraft draft);
typedef IncidentLocationPicker =
    Future<IncidentLocation?> Function(
      BuildContext context,
      IncidentLocation? current,
    );

class IncidentReportDraft {
  IncidentReportDraft({
    required this.location,
    this.locationNote,
    required this.type,
    required this.description,
    required List<Uint8List> photos,
  }) : photos = List.unmodifiable(photos.map(Uint8List.fromList));
  final String type, description;
  final IncidentLocation location;
  final String? locationNote;
  final List<Uint8List> photos;
}

class IncidentReportPage extends StatefulWidget {
  const IncidentReportPage({
    super.key,
    this.buildingId,
    this.buildingName,
    this.initialFloorId,
    this.initialFloorName,
    this.focusPoiId,
    this.initialLocation,
    this.locationPicker,
    this.mapSource,
    this.photoPicker,
    this.demoSender,
  });
  final String? buildingId, buildingName, initialFloorId, initialFloorName;

  final String? focusPoiId;
  final IncidentLocation? initialLocation;
  final IncidentLocationPicker? locationPicker;
  final BuildingMapRemoteDataSource? mapSource;
  final IncidentPhotoPicker? photoPicker;

  final IncidentReportSender? demoSender;
  @override
  State<IncidentReportPage> createState() => _IncidentReportPageState();
}

class _IncidentReportPageState extends State<IncidentReportPage> {
  static const _incidentTypes = <String, IconData>{
    'Vệ sinh': Icons.cleaning_services_outlined,
    'Thiết bị hỏng': Icons.build_outlined,
    'An toàn': Icons.shield_outlined,
    'Bản đồ sai': Icons.map_outlined,
    'Cửa hàng đóng cửa': Icons.storefront_outlined,
    'Lối đi bị cản / khó tiếp cận': Icons.accessible_outlined,
    'Đồ thất lạc': Icons.search_outlined,
    'Sự cố khác': Icons.more_horiz,
  };

  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _description = TextEditingController();
  final _locationNote = TextEditingController();
  late IncidentLocation? _location =
      widget.initialLocation?.isValid == true &&
          widget.initialLocation?.buildingId == widget.buildingId
      ? widget.initialLocation
      : null;
  bool _selectingLocation = false;
  String? _locationError;
  final _photos = <Uint8List>[];
  final _picker = ImagePicker();
  String? _type, _photoError;
  bool _picking = false, _allowLeave = false, _confirmingLeave = false;
  bool _sending = false, _sent = false;
  String? _sendError, _createdReportId;
  bool get _dirty =>
      _type != null ||
      _description.text.isNotEmpty ||
      _photos.isNotEmpty ||
      _location != null ||
      _locationNote.text.isNotEmpty;

  @override
  void dispose() {
    _description.dispose();
    _locationNote.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_confirmingLeave || _picking || _sending || _selectingLocation) return;
    _confirmingLeave = true;
    final discard =
        _sent ||
        !_dirty ||
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: WfDashColors.cardBackground,
                surfaceTintColor: WayFloTokens.transparent,
                shape: RoundedRectangleBorder(borderRadius: WfDashRadius.all),
                title: const Text('Bỏ bản nháp?'),
                content: const Text(
                  'Nội dung và ảnh chưa được lưu. Bạn có muốn rời trang không?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Tiếp tục sửa'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Bỏ bản nháp'),
                  ),
                ],
              ),
            ) ==
            true;
    _confirmingLeave = false;
    if (!mounted || !discard) return;
    setState(() => _allowLeave = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _pick(ImageSource source) async {
    if (_picking || _sending || _photos.length >= 3) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _picking = true;
      _photoError = null;
    });
    try {
      final List<XFile> files;
      if (widget.photoPicker != null) {
        files = await widget.photoPicker!(source);
      } else if (source == ImageSource.camera) {
        final file = await _picker.pickImage(
          source: source,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 80,
        );
        files = [?file];
      } else {
        files = await _picker.pickMultiImage(
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 80,
        );
      }
      final remaining = 3 - _photos.length;
      final added = <Uint8List>[];
      String? error = files.length > remaining
          ? 'Chỉ thêm tối đa 3 ảnh. Các ảnh vượt giới hạn không được thêm.'
          : null;
      for (final file in files.take(remaining)) {
        if (await file.length() > 5 * 1024 * 1024) {
          error = 'Ảnh quá lớn. Vui lòng chọn ảnh không quá 5 MB.';
          continue;
        }
        final bytes = await file.readAsBytes();
        if (bytes.isEmpty) {
          error = 'Ảnh trống, vui lòng chọn ảnh khác.';
          continue;
        }
        added.add(bytes);
      }
      if (!mounted) return;
      setState(() {
        _photos.addAll(added);
        _photoError = error;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _photoError =
              'Chưa mở được camera hoặc thư viện. Kiểm tra quyền truy cập và thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _preview(Uint8List photo) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: WfDashColors.cardBackground,
        surfaceTintColor: WayFloTokens.transparent,
        shape: RoundedRectangleBorder(borderRadius: WfDashRadius.all),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: InteractiveViewer(
                child: Image.memory(
                  photo,
                  fit: BoxFit.contain,
                  errorBuilder: (_, error, stack) => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('Không thể xem ảnh này.'),
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Đóng'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_sending || _picking || _selectingLocation || _sent) return;
    FocusScope.of(context).unfocus();
    final valid = _form.currentState?.validate() ?? false;
    setState(
      () => _locationError = _location == null
          ? 'Vui lòng chọn điểm xảy ra sự cố trên bản đồ.'
          : null,
    );
    if (_location == null) {
      if (_scroll.hasClients) {
        await _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
      return;
    }
    if (!valid) return;
    final draft = IncidentReportDraft(
      location: _location!,
      locationNote: _locationNote.text.trim().isEmpty
          ? null
          : _locationNote.text.trim(),
      type: _type!,
      description: _description.text.trim(),
      photos: _photos,
    );
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      final sender = widget.demoSender;
      if (sender != null) {
        await sender(draft);
      } else {
        final buildingId = widget.buildingId;
        if (buildingId == null || buildingId.isEmpty) {
          throw StateError('missing building id');
        }
        final created = await AppDependencies.incidents.create(
          buildingId,
          IncidentCreateInput(
            category: _category(draft.type),
            description: draft.description,
            floorId: draft.location.floorId,
            x: draft.location.x,
            y: draft.location.y,
            locationNote: draft.locationNote,
            photos: draft.photos,
          ),
        );
        _createdReportId = created['incidentReportId']?.toString();
      }
      if (mounted) {
        setState(() => _sent = true);
        AppTopNotification.showSuccess(context, 'Đã gửi báo cáo sự cố.');
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _sendError =
              'Chưa gửi được báo cáo. Nội dung và ảnh vẫn được giữ, bạn có thể thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _chooseLocation() async {
    if (_selectingLocation ||
        _sending ||
        widget.buildingId?.isNotEmpty != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _selectingLocation = true);
    try {
      final point = widget.locationPicker != null
          ? await widget.locationPicker!(context, _location)
          : await Navigator.of(context).push<IncidentLocation>(
              MaterialPageRoute(
                builder: (_) => IncidentLocationPickerPage(
                  buildingId: widget.buildingId!,
                  buildingName: widget.buildingName,
                  initialFloorId: widget.initialFloorId,
                  initialFloorName: widget.initialFloorName,
                  focusPoiId: widget.focusPoiId,
                  initialLocation: _location,
                  dataSource: widget.mapSource,
                ),
              ),
            );
      if (!mounted || point == null) return;
      if (!point.isValid || point.buildingId != widget.buildingId) {
        setState(
          () => _locationError = 'Vị trí không hợp lệ. Vui lòng chọn lại điểm.',
        );
        return;
      }
      setState(() {
        _location = point;
        _locationError = null;
        _sendError = null;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _locationError =
              'Chưa mở được bộ chọn vị trí. Nội dung vẫn được giữ, vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _selectingLocation = false);
    }
  }

  String _category(String type) {
    final normalized = type.toLowerCase();
    if (normalized.contains('thiết bị')) return 'FACILITY_BROKEN';
    if (normalized.contains('an toàn')) return 'SAFETY';
    if (normalized.contains('bản đồ') || normalized.contains('thông tin')) {
      return 'MAP_WRONG';
    }
    if (normalized.contains('cản') || normalized.contains('tiếp cận')) {
      return 'SAFETY';
    }
    if (normalized.contains('đóng cửa')) return 'OTHER';
    if (normalized.contains('hỏng')) return 'FACILITY_BROKEN';
    if (normalized.contains('vệ sinh')) return 'CLEANLINESS';
    if (normalized.contains('thất lạc')) return 'LOST_AND_FOUND';
    return 'OTHER';
  }

  Future<void> _choosePhotoSource() async {
    if (_picking || _sending || _photos.length >= 3) return;
    FocusScope.of(context).unfocus();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      isScrollControlled: true,
      backgroundColor: WayFloTokens.bgPrimary,
      showDragHandle: true,
      builder: (sheetContext) => SingleChildScrollView(
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Thêm ảnh hiện trường',
                    style: WayFloTypography.headline,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Chụp ảnh'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Thư viện'),
                  onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted && source != null) await _pick(source);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _allowLeave || _sent || (!_dirty && !_picking && !_sending),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave();
    },
    child: VisitorFlowScaffold(
      appBar: AppBar(
        backgroundColor: WayFloTokens.transparent,
        foregroundColor: WfDashColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: MediaQuery.textScalerOf(context).scale(14) > 20
            ? 90
            : 56,
        title: const Text('Báo cáo sự cố'),
        leading: AppBackButton(tooltip: 'Quay lại', onPressed: _leave),
      ),
      bottom: _sent ? null : _actions(),
      body: _sent
          ? _successView()
          : ColoredBox(
              color: WayFloTokens.transparent,
              child: AbsorbPointer(
                absorbing: _sending,
                child: Form(
                  key: _form,
                  child: SingleChildScrollView(
                    key: const ValueKey('incident-report-scroll'),
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        VisitorFlowCard(child: _placeContext()),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed:
                              widget.buildingId?.isNotEmpty == true &&
                                  !_selectingLocation
                              ? _chooseLocation
                              : null,
                          icon: const Icon(Icons.add_location_alt_outlined),
                          label: Text(
                            _location == null
                                ? 'Chọn điểm trên bản đồ'
                                : 'Đổi vị trí',
                          ),
                        ),
                        if (_locationError != null)
                          Text(
                            _locationError!,
                            style: WayFloTypography.caption.copyWith(
                              color: WfDashColors.danger,
                            ),
                          ),
                        const SizedBox(height: 10),
                        TextFormField(
                          key: const ValueKey('incident-location-note'),
                          controller: _locationNote,
                          maxLength: 255,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Ghi chú vị trí (không bắt buộc)',
                            hintText:
                                'Ví dụ: Dưới chân thang cuốn, cạnh cửa ra vào…',
                          ),
                        ),
                        const Divider(height: 28),
                        const Text(
                          'Loại sự cố *',
                          style: WayFloTypography.headline,
                        ),
                        const SizedBox(height: WayFloTokens.space8),
                        FormField<String>(
                          validator: (_) => _type == null
                              ? 'Vui lòng chọn loại sự cố.'
                              : null,
                          builder: (field) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _typeDropdown(field),
                              if (field.hasError)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    field.errorText!,
                                    style: WayFloTypography.caption.copyWith(
                                      color: WfDashColors.danger,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Mô tả sự cố *',
                          style: WayFloTypography.headline,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Cho chúng tôi biết điều bạn gặp phải.',
                          style: WayFloTypography.caption.copyWith(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            color: WayFloTokens.bgPrimary,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: WfDashColors.cardBorder),
                          ),
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                key: const ValueKey('incident-description'),
                                controller: _description,
                                minLines: 3,
                                maxLines: 6,
                                maxLength: 1000,
                                style: WayFloTypography.body.copyWith(
                                  color: WfDashColors.text,
                                ),
                                onChanged: (_) => setState(() {}),
                                validator: (value) =>
                                    (value ?? '').trim().isEmpty
                                    ? 'Vui lòng mô tả sự cố bạn gặp.'
                                    : null,
                                decoration: InputDecoration(
                                  hintText:
                                      'Ví dụ: Sàn cạnh thang cuốn bị đổ nước, rất trơn…',
                                  hintStyle: WayFloTypography.body.copyWith(
                                    color: WfDashInput.placeholder,
                                  ),
                                  counterText: '',
                                  filled: false,
                                  contentPadding: EdgeInsets.all(12),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  errorBorder: InputBorder.none,
                                  focusedErrorBorder: InputBorder.none,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  '${_description.text.characters.length}/1000',
                                  textAlign: TextAlign.right,
                                  style: WayFloTypography.caption.copyWith(
                                    color: WfDashColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Ảnh đính kèm (${_photos.length}/3)',
                              style: WayFloTypography.headline,
                            ),
                            Text(
                              '(không bắt buộc)',
                              style: WayFloTypography.caption.copyWith(
                                color: WfDashColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_photos.isNotEmpty) ...[
                          _photoPreviews(),
                          const SizedBox(height: 10),
                        ],
                        _addPhotoAction(),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.privacy_tip_outlined,
                              size: 18,
                              color: WfDashColors.textSecondary,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Tránh chụp thông tin cá nhân của người khác.',
                                style: WayFloTypography.caption.copyWith(
                                  color: WfDashColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_picking)
                          const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: WayFloLoading(label: 'Đang tải ảnh lên…'),
                          ),
                        if (_photoError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              _photoError!,
                              style: WayFloTypography.caption.copyWith(
                                color: WfDashColors.danger,
                              ),
                            ),
                          ),
                        if (_compactActions) ...[
                          const SizedBox(height: 16),
                          const SizedBox(height: 8),
                          Text(
                            'Nội dung chỉ giữ khi trang còn mở.',
                            style: WayFloTypography.caption.copyWith(
                              color: WfDashColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
    ),
  );

  Widget _placeContext() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: WfDashColors.tint50,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(
          Icons.location_on_outlined,
          color: WfDashColors.primary,
          size: 25,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _location == null
                  ? 'Vị trí xảy ra sự cố *'
                  : 'Điểm đã chọn · ${catalogFloorLabel(_location!.floorName)}',
              style: WayFloTypography.headline,
            ),
            const SizedBox(height: 4),
            Text(
              [
                    widget.buildingName,
                    if (_location == null && widget.initialFloorName != null)
                      catalogFloorLabel(widget.initialFloorName!),
                  ]
                  .whereType<String>()
                  .where((text) => text.trim().isNotEmpty)
                  .join(' · '),
              style: WayFloTypography.body.copyWith(
                color: WfDashColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _location == null
                  ? 'Chọn một điểm cụ thể trên mặt bằng. Báo cáo không gắn với gian hàng.'
                  : 'Vị trí do bạn xác nhận trên bản đồ, không phải định vị GPS.',
              style: WayFloTypography.caption.copyWith(
                color: WfDashColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _typeDropdown(FormFieldState<String> field) => LayoutBuilder(
    builder: (context, constraints) => MenuAnchor(
      consumeOutsideTap: true,
      crossAxisUnconstrained: false,
      alignmentOffset: const Offset(0, WayFloTokens.space4),
      style: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(WayFloTokens.bgPrimary),
        surfaceTintColor: const WidgetStatePropertyAll(
          WayFloTokens.transparent,
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.all(WayFloTokens.space4),
        ),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: WayFloTokens.radiusControl),
        ),
        minimumSize: WidgetStatePropertyAll(Size(constraints.maxWidth, 0)),
        maximumSize: WidgetStatePropertyAll(
          Size(constraints.maxWidth, double.infinity),
        ),
      ),
      menuChildren: [
        for (final type in _incidentTypes.keys)
          MenuItemButton(
            style: MenuItemButton.styleFrom(
              minimumSize: const Size(0, WayFloTokens.minimumTouchTarget),
              padding: const EdgeInsets.symmetric(
                horizontal: WayFloTokens.space12,
                vertical: WayFloTokens.space8,
              ),
              backgroundColor: _type == type ? WfDashColors.tint50 : null,
            ),
            onPressed: () {
              setState(() => _type = type);
              field.didChange(type);
            },
            child: Semantics(
              selected: _type == type,
              child: Row(
                children: [
                  Expanded(child: Text(type, style: WayFloTypography.body)),
                  if (_type == type) ...[
                    const SizedBox(width: WayFloTokens.space8),
                    const Icon(Icons.check, color: WfDashColors.primary),
                  ],
                ],
              ),
            ),
          ),
      ],
      builder: (context, controller, child) => OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: WayFloTokens.bgPrimary,
          minimumSize: const Size(0, WayFloTokens.minimumTouchTarget),
          padding: const EdgeInsets.all(WayFloTokens.space12),
          shape: const RoundedRectangleBorder(
            borderRadius: WayFloTokens.radiusControl,
          ),
          side: BorderSide(
            color: field.hasError
                ? WfDashColors.danger
                : controller.isOpen
                ? WfDashColors.primary
                : WfDashColors.cardBorder,
          ),
        ),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        child: Row(
          children: [
            Icon(
              _incidentTypes[_type] ?? Icons.info_outline,
              size: 20,
              color: WfDashColors.textSecondary,
            ),
            const SizedBox(width: WayFloTokens.space8),
            Expanded(
              child: Text(
                _type ?? 'Chọn loại sự cố',
                style: WayFloTypography.body.copyWith(
                  color: _type == null
                      ? WfDashColors.textSecondary
                      : WfDashColors.text,
                ),
              ),
            ),
            const SizedBox(width: WayFloTokens.space8),
            Icon(
              controller.isOpen
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              color: WfDashColors.textSecondary,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _photoPreviews() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (var i = 0; i < _photos.length; i++)
        SizedBox(
          width: 96,
          height: 96,
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Semantics(
                    label: 'Xem ảnh ${i + 1}',
                    button: true,
                    child: InkWell(
                      onTap: () => _preview(_photos[i]),
                      child: Image.memory(
                        _photos[i],
                        fit: BoxFit.cover,
                        cacheWidth: 288,
                        errorBuilder: (_, error, stack) => const Center(
                          child: Icon(Icons.broken_image_outlined),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: IconButton.filled(
                  tooltip: 'Xóa ảnh ${i + 1}',
                  style: IconButton.styleFrom(
                    backgroundColor: WayFloTokens.bgPrimary,
                    foregroundColor: WfDashColors.text,
                  ),
                  onPressed: _picking
                      ? null
                      : () => setState(() => _photos.removeAt(i)),
                  icon: const Icon(Icons.close, size: 16),
                ),
              ),
            ],
          ),
        ),
    ],
  );

  Widget _addPhotoAction() => Material(
    color: WayFloTokens.bgPrimary,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: _picking || _photos.length >= 3 ? null : _choosePhotoSource,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: WfDashColors.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: WfDashColors.tint50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: WfDashColors.primary.withValues(alpha: .3),
                ),
              ),
              child: Icon(
                _photos.length >= 3
                    ? Icons.check
                    : Icons.add_photo_alternate_outlined,
                size: 28,
                color: WfDashColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _photos.length >= 3
                        ? 'Đã đủ 3 ảnh'
                        : 'Thêm ảnh hiện trường',
                    style: WayFloTypography.button,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tối đa 3 ảnh · 5 MB/ảnh',
                    style: WayFloTypography.caption.copyWith(
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right,
              color: WfDashColors.textSecondary,
              size: 22,
            ),
          ],
        ),
      ),
    ),
  );

  bool get _compactActions =>
      MediaQuery.sizeOf(context).height < 500 ||
      MediaQuery.textScalerOf(context).scale(14) > 22 ||
      MediaQuery.viewInsetsOf(context).bottom > 0;

  bool get _canSubmit =>
      widget.demoSender != null || widget.buildingId?.isNotEmpty == true;

  Widget _missingContextNotice() => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: WfDashColors.tint50,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, color: WfDashColors.primary, size: 20),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Thiếu thông tin tòa nhà nên chưa thể gửi báo cáo.',
            style: WayFloTypography.caption.copyWith(
              color: WfDashColors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _actions() => Container(
    decoration: const BoxDecoration(
      color: WayFloTokens.transparent,
      border: Border(top: BorderSide(color: WfDashColors.cardBorder)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_canSubmit && !_compactActions) ...[
              _missingContextNotice(),
              const SizedBox(height: 10),
            ],
            if (_sendError != null) ...[
              Text(
                _sendError!,
                style: WayFloTypography.caption.copyWith(
                  color: WfDashColors.danger,
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_sending)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: WayFloLoading(label: 'Đang gửi báo cáo…'),
              ),
            AppPrimaryButton(
              text: _sending
                  ? 'Đang gửi…'
                  : _sendError != null
                  ? 'Thử gửi lại'
                  : _canSubmit
                  ? 'Gửi báo cáo'
                  : 'Chưa thể gửi báo cáo',
              icon: Icons.flag_outlined,
              onPressed:
                  _picking || _sending || _selectingLocation || !_canSubmit
                  ? null
                  : _submit,
            ),
            if (!_compactActions) ...[
              const SizedBox(height: 6),
              Text(
                'Nội dung chỉ giữ khi trang còn mở.',
                textAlign: TextAlign.center,
                style: WayFloTypography.caption.copyWith(
                  color: WfDashColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );

  Widget _successView() => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: WfDashColors.primary,
              size: 40,
            ),
            const SizedBox(height: 20),
            Text(
              'Đã gửi báo cáo',
              textAlign: TextAlign.center,
              style: WayFloTypography.title1.copyWith(color: WfDashColors.text),
            ),
            const SizedBox(height: 12),
            Text(
              'Báo cáo và hình ảnh đã được dịch vụ tiếp nhận.',
              textAlign: TextAlign.center,
              style: WayFloTypography.body.copyWith(
                color: WfDashColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Điểm đã chọn · ${catalogFloorLabel(_location!.floorName)}',
              style: WayFloTypography.button,
            ),
            const SizedBox(height: 6),
            Text(
              [
                widget.buildingName,
                _location?.floorName,
              ].whereType<String>().join(' · '),
            ),
            const Divider(height: 28),
            Text(_type!),
            const SizedBox(height: 8),
            Text(_description.text.trim(), style: WayFloTypography.body),
            const SizedBox(height: 8),
            Text('${_photos.length} ảnh đính kèm'),
            const SizedBox(height: 24),
            if (_createdReportId?.isNotEmpty == true) ...[
              AppPrimaryButton(
                text: 'Xem báo cáo',
                icon: Icons.receipt_long_outlined,
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) =>
                        VisitorIncidentDetailPage(reportId: _createdReportId!),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: _leave,
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Quay lại'),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _card(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: WfDashColors.cardBackground,
      borderRadius: WfDashRadius.all,
      border: Border.all(color: WfDashColors.cardBorder),
    ),
    child: child,
  );
}

class IncidentReportButton extends StatelessWidget {
  const IncidentReportButton({super.key, required this.onPressed});
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: WfDashColors.primary,
      backgroundColor: WfDashColors.cardBackground,
      minimumSize: const Size(double.infinity, 48),
      side: const BorderSide(color: WfDashColors.cardBorder),
      shape: RoundedRectangleBorder(borderRadius: WfDashRadius.all),
    ),
    icon: const Icon(Icons.report_problem_outlined, size: 19),
    label: const Text('Báo cáo sự cố', style: WayFloTypography.button),
  );
}
