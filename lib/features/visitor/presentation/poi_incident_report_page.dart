import 'package:flutter/cupertino.dart';
import 'package:wayflo_mobile/features/incidents/presentation/visitor_incident_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_source.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import '../../building/presentation/pages/building_poi_list_page.dart'
    show catalogFloorLabel;

typedef IncidentPhotoPicker = Future<List<XFile>> Function(ImageSource source);
typedef IncidentReportSender = Future<void> Function(IncidentReportDraft draft);

class IncidentReportDraft {
  IncidentReportDraft({
    required this.poiId,
    this.buildingId,
    required this.type,
    required this.description,
    required List<Uint8List> photos,
  }) : photos = List.unmodifiable(photos.map(Uint8List.fromList));
  final String poiId, type, description;
  final String? buildingId;
  final List<Uint8List> photos;
}

class PoiIncidentReportPage extends StatefulWidget {
  const PoiIncidentReportPage({
    super.key,
    required this.poiId,
    required this.poiName,
    this.buildingId,
    this.buildingName,
    this.floorName,
    this.photoPicker,
    this.demoSender,
  });
  final String poiId, poiName;
  final String? buildingId, buildingName, floorName;
  final IncidentPhotoPicker? photoPicker;

  /// Test seam; production submits through [AppDependencies.incidents].
  final IncidentReportSender? demoSender;
  @override
  State<PoiIncidentReportPage> createState() => _PoiIncidentReportPageState();
}

class _PoiIncidentReportPageState extends State<PoiIncidentReportPage> {
  final _form = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _photos = <Uint8List>[];
  final _picker = ImagePicker();
  String? _type, _photoError;
  bool _picking = false, _allowLeave = false, _confirmingLeave = false;
  bool _sending = false, _sent = false;
  String? _sendError;
  bool get _dirty =>
      _type != null || _description.text.isNotEmpty || _photos.isNotEmpty;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    if (_confirmingLeave || _picking || _sending) return;
    _confirmingLeave = true;
    final discard =
        _sent ||
        !_dirty ||
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: WfDashColors.cardBackground,
                surfaceTintColor: Colors.transparent,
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
        surfaceTintColor: Colors.transparent,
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
    if (_sending || _picking || _sent) return;
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    final draft = IncidentReportDraft(
      poiId: widget.poiId,
      buildingId: widget.buildingId,
      type: _type!,
      description: _description.text.trim(),
      photos: _photos,
    );
    setState(() {
      _sending = true;
      _sendError = null;
    });
    String? createdId;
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
            poiId: draft.poiId,
            locationNote: [widget.floorName, widget.poiName]
                .whereType<String>()
                .where((value) => value.isNotEmpty)
                .join(' · '),
            photos: draft.photos,
          ),
        );
        createdId = created['incidentReportId']?.toString();
      }
      if (mounted) setState(() => _sent = true);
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
    if (!_sent) return;
    if (!mounted) return;
    final open = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Column(
          children: [
            Icon(
              Icons.check_circle_outline,
              color: WfDashColors.primary,
              size: 36,
            ),
            SizedBox(height: 12),
            Text('Đã tiếp nhận báo cáo'),
          ],
        ),
        content: const Text('Bạn có thể theo dõi trong Báo cáo của tôi.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Đóng'),
          ),
          if (createdId?.isNotEmpty == true)
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Xem báo cáo'),
            ),
        ],
      ),
    );
    if (open == true && mounted && createdId != null) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => VisitorIncidentDetailPage(reportId: createdId!),
        ),
      );
    }
  }

  String _category(String type) {
    final normalized = type.toLowerCase();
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
      backgroundColor: Colors.white,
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
                    style: WfDashTextStyle.cardTitle(),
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
        backgroundColor: Colors.transparent,
        foregroundColor: WfDashColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: MediaQuery.textScalerOf(context).scale(14) > 20
            ? 90
            : 56,
        title: const Text('Báo cáo sự cố', style: WfDashTextStyle.pageTitle()),
        leading: IconButton(
          tooltip: 'Quay lại',
          onPressed: _leave,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      bottom: _sent ? null : _actions(),
      body: _sent
          ? _successView()
          : ColoredBox(
              color: Colors.transparent,
              child: AbsorbPointer(
                absorbing: _sending,
                child: Form(
                  key: _form,
                  child: SingleChildScrollView(
                    key: const ValueKey('incident-report-scroll'),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        VisitorFlowCard(child: _placeContext()),
                        const Divider(height: 28),
                        const Text(
                          'Bạn gặp vấn đề gì? *',
                          style: WfDashTextStyle.cardTitle(),
                        ),
                        const SizedBox(height: 10),
                        FormField<String>(
                          validator: (_) => _type == null
                              ? 'Vui lòng chọn loại sự cố.'
                              : null,
                          builder: (field) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final (type, icon) in const [
                                (
                                  'Thông tin địa điểm không đúng',
                                  Icons.info_outline,
                                ),
                                (
                                  'Cửa hàng đóng cửa',
                                  Icons.storefront_outlined,
                                ),
                                (
                                  'Lối đi bị cản / khó tiếp cận',
                                  Icons.accessible_outlined,
                                ),
                                ('Sự cố khác', Icons.more_horiz),
                              ])
                                _typeOption(type, icon, field),
                              if (field.hasError)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    field.errorText!,
                                    style: const WfDashTextStyle.caption(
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
                          style: WfDashTextStyle.cardTitle(),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Cho chúng tôi biết điều bạn gặp phải.',
                          style: WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFBFE),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: WfDashColors.cardBorder),
                          ),
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _description,
                                minLines: 3,
                                maxLines: 6,
                                maxLength: 1000,
                                style: const WfDashTextStyle.body(
                                  color: WfDashColors.text,
                                ),
                                onChanged: (_) => setState(() {}),
                                validator: (value) =>
                                    (value ?? '').trim().isEmpty
                                    ? 'Vui lòng mô tả sự cố bạn gặp.'
                                    : null,
                                decoration: const InputDecoration(
                                  hintText:
                                      'Ví dụ: Thông tin tầng của cửa hàng chưa đúng…',
                                  hintStyle: WfDashTextStyle.body(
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
                                  style: const WfDashTextStyle.caption(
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
                              style: const WfDashTextStyle.cardTitle(),
                            ),
                            const Text(
                              '(không bắt buộc)',
                              style: WfDashTextStyle.caption(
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
                        const Row(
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
                                style: WfDashTextStyle.caption(
                                  color: WfDashColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_picking)
                          const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: LinearProgressIndicator(minHeight: 2),
                          ),
                        if (_photoError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              _photoError!,
                              style: const WfDashTextStyle.caption(
                                color: WfDashColors.danger,
                              ),
                            ),
                          ),
                        if (_compactActions) ...[
                          const SizedBox(height: 16),
                          const SizedBox(height: 8),
                          const Text(
                            'Nội dung chỉ giữ khi trang còn mở.',
                            style: WfDashTextStyle.caption(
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
          Icons.storefront_outlined,
          color: WfDashColors.primary,
          size: 25,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.poiName, style: const WfDashTextStyle.cardTitle()),
            const SizedBox(height: 4),
            Text(
              [
                    widget.buildingName,
                    if (widget.floorName != null)
                      catalogFloorLabel(widget.floorName!),
                  ]
                  .whereType<String>()
                  .where((text) => text.trim().isNotEmpty)
                  .join(' · '),
              style: const WfDashTextStyle.body(
                color: WfDashColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _typeOption(String type, IconData icon, FormFieldState<String> field) {
    final selected = _type == type;
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? WfDashColors.tint50 : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() => _type = type);
            field.didChange(type);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: selected
                ? null
                : const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: WfDashColors.cardBorder),
                    ),
                  ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: selected
                      ? WfDashColors.primary
                      : WfDashColors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(type, style: const WfDashTextStyle.body()),
                ),
                const SizedBox(width: 10),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 22,
                  color: selected
                      ? WfDashColors.primary
                      : WfDashColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
                    backgroundColor: Colors.white,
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
    color: Colors.white,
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
                    style: const WfDashTextStyle.button(),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tối đa 3 ảnh · 5 MB/ảnh',
                    style: WfDashTextStyle.caption(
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
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, color: WfDashColors.primary, size: 20),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Thiếu thông tin tòa nhà nên chưa thể gửi báo cáo.',
            style: WfDashTextStyle.caption(color: WfDashColors.textSecondary),
          ),
        ),
      ],
    ),
  );

  Widget _actions() => Container(
    decoration: const BoxDecoration(
      color: Colors.transparent,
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
                style: const WfDashTextStyle.caption(
                  color: WfDashColors.danger,
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_sending)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: LinearProgressIndicator(minHeight: 2),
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
              onPressed: _picking || _sending || !_canSubmit ? null : _submit,
            ),
            if (!_compactActions) ...[
              const SizedBox(height: 6),
              const Text(
                'Nội dung chỉ giữ khi trang còn mở.',
                textAlign: TextAlign.center,
                style: WfDashTextStyle.caption(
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
            const Text(
              'Đã gửi báo cáo',
              textAlign: TextAlign.center,
              style: WfDashTextStyle.pageTitle(color: WfDashColors.text),
            ),
            const SizedBox(height: 12),
            const Text(
              'Báo cáo và hình ảnh đã được dịch vụ tiếp nhận.',
              textAlign: TextAlign.center,
              style: WfDashTextStyle.body(color: WfDashColors.textSecondary),
            ),
            const SizedBox(height: 24),
            Text(widget.poiName, style: const WfDashTextStyle.button()),
            const SizedBox(height: 6),
            Text(
              [
                widget.buildingName,
                widget.floorName,
              ].whereType<String>().join(' · '),
            ),
            const Divider(height: 28),
            Text(_type!),
            const SizedBox(height: 8),
            Text(_description.text.trim(), style: const WfDashTextStyle.body()),
            const SizedBox(height: 8),
            Text('${_photos.length} ảnh đính kèm'),
            const SizedBox(height: 24),
            AppPrimaryButton(
              text: 'Quay lại chi tiết POI',
              icon: Icons.arrow_back_rounded,
              onPressed: _leave,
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

class PoiIncidentReportButton extends StatelessWidget {
  const PoiIncidentReportButton({super.key, required this.onPressed});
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
    label: const Text('Báo cáo sự cố', style: WfDashTextStyle.button()),
  );
}
