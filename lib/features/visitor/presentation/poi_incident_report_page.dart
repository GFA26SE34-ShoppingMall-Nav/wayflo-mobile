import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';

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

/// A report draft only: no backend incident endpoint exists yet.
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

  /// Test seam for simulated submission; this page does not call a backend.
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
  bool _sending = false, _sent = false, _simulateFailure = false;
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
                backgroundColor: AppColors.surface,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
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
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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

  Future<void> _submitDemo() async {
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
    try {
      if (widget.demoSender != null) {
        await widget.demoSender!(draft);
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (_simulateFailure) throw StateError('Demo failure');
      }
      if (mounted) setState(() => _sent = true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _sendError =
              'Chưa gửi được báo cáo mẫu. Nội dung và ảnh vẫn được giữ, bạn có thể thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _allowLeave || _sent || (!_dirty && !_picking && !_sending),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave();
    },
    child: DiscoveryTheme(
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          title: const Text(
            'Báo cáo sự cố',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
          ),
          leading: IconButton(
            onPressed: _leave,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        body: _sent
            ? _successView()
            : AbsorbPointer(
                absorbing: _sending,
                child: Form(
                  key: _form,
                  child: SingleChildScrollView(
                    key: const ValueKey('incident-report-scroll'),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                color: AppColors.primary,
                                size: 18,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Bản demo · Chưa gửi báo cáo hoặc tải ảnh lên máy chủ.',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _card(
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.storefront_rounded,
                                  color: AppColors.primary,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'ĐỊA ĐIỂM BÁO CÁO',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      widget.poiName,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      [widget.buildingName, widget.floorName]
                                          .whereType<String>()
                                          .where(
                                            (text) => text.trim().isNotEmpty,
                                          )
                                          .join(' · '),
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _section(
                          'Loại sự cố *',
                          'Chọn vấn đề bạn gặp tại địa điểm này.',
                          [
                            FormField<String>(
                              validator: (_) => _type == null
                                  ? 'Vui lòng chọn loại sự cố.'
                                  : null,
                              builder: (field) => Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final type in [
                                        'Thông tin địa điểm không đúng',
                                        'Cửa hàng đóng cửa',
                                        'Lối đi bị cản / khó tiếp cận',
                                        'Sự cố khác',
                                      ])
                                        ChoiceChip(
                                          label: Text(type),
                                          selected: _type == type,
                                          selectedColor: AppColors.primary,
                                          backgroundColor:
                                              AppColors.surfaceSoft,
                                          checkmarkColor: Colors.white,
                                          labelStyle: TextStyle(
                                            color: _type == type
                                                ? Colors.white
                                                : AppColors.textSecondary,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12.5,
                                          ),
                                          side: BorderSide(
                                            color: _type == type
                                                ? AppColors.primary
                                                : AppColors.border,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              22,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 6,
                                          ),
                                          onSelected: (_) {
                                            setState(() => _type = type);
                                            field.didChange(type);
                                          },
                                        ),
                                    ],
                                  ),
                                  if (field.hasError)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        field.errorText!,
                                        style: const TextStyle(
                                          color: AppColors.error,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _section(
                          'Mô tả sự cố *',
                          'Thông tin cụ thể giúp nhân viên hiểu rõ vấn đề.',
                          [
                            TextFormField(
                              controller: _description,
                              minLines: 4,
                              maxLines: 7,
                              maxLength: 1000,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                height: 1.5,
                              ),
                              onChanged: (_) => setState(() {}),
                              validator: (value) => (value ?? '').trim().isEmpty
                                  ? 'Vui lòng mô tả sự cố bạn gặp.'
                                  : null,
                              decoration: InputDecoration(
                                hintText:
                                    'Điều gì đang xảy ra tại địa điểm này?',
                                hintStyle: const TextStyle(
                                  color: AppColors.hint,
                                  fontSize: 14,
                                ),
                                filled: true,
                                fillColor: AppColors.background,
                                contentPadding: const EdgeInsets.all(14),
                                border: _inputBorder(AppColors.border),
                                enabledBorder: _inputBorder(AppColors.border),
                                focusedBorder: _inputBorder(
                                  AppColors.primary,
                                  width: 1.5,
                                ),
                                errorBorder: _inputBorder(AppColors.error),
                                focusedErrorBorder: _inputBorder(
                                  AppColors.error,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _section(
                          'Hình ảnh (${_photos.length}/3)',
                          'Không bắt buộc · Tối đa 3 ảnh, mỗi ảnh không quá 5 MB.',
                          [
                            if (_photos.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 24,
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: const Column(
                                  children: [
                                    Icon(
                                      Icons.add_photo_alternate_outlined,
                                      size: 30,
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Thêm ảnh minh họa sự cố',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (var i = 0; i < _photos.length; i++)
                                  SizedBox(
                                    width: 100,
                                    height: 110,
                                    child: Stack(
                                      children: [
                                        Positioned.fill(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            child: InkWell(
                                              onTap: () => _preview(_photos[i]),
                                              child: Image.memory(
                                                _photos[i],
                                                fit: BoxFit.cover,
                                                cacheWidth: 300,
                                                errorBuilder:
                                                    (
                                                      _,
                                                      error,
                                                      stack,
                                                    ) => const Center(
                                                      child: Icon(
                                                        Icons
                                                            .broken_image_outlined,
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
                                              backgroundColor:
                                                  AppColors.surface,
                                              foregroundColor:
                                                  AppColors.textPrimary,
                                            ),
                                            onPressed: _picking
                                                ? null
                                                : () => setState(
                                                    () => _photos.removeAt(i),
                                                  ),
                                            icon: const Icon(
                                              Icons.close,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _photoButton(
                                  'Chụp ảnh',
                                  Icons.camera_alt_outlined,
                                  ImageSource.camera,
                                ),
                                _photoButton(
                                  'Thư viện',
                                  Icons.photo_library_outlined,
                                  ImageSource.gallery,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Tránh chụp thông tin cá nhân của người khác.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                height: 1.5,
                              ),
                            ),
                            if (_picking)
                              const Padding(
                                padding: EdgeInsets.only(top: 10),
                                child: LinearProgressIndicator(
                                  minHeight: 2,
                                  color: AppColors.primary,
                                ),
                              ),
                            if (_photoError != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  _photoError!,
                                  style: const TextStyle(
                                    color: AppColors.error,
                                    fontSize: 12,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Mô phỏng gửi thất bại',
                            style: TextStyle(fontSize: 13),
                          ),
                          subtitle: const Text(
                            'Chỉ dùng để xem luồng lỗi trong bản demo.',
                            style: TextStyle(fontSize: 11),
                          ),
                          value: _simulateFailure,
                          onChanged: (value) =>
                              setState(() => _simulateFailure = value),
                        ),
                        if (_sendError != null) ...[
                          _card(
                            Text(
                              _sendError!,
                              style: const TextStyle(
                                color: AppColors.error,
                                height: 1.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (_sending)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: LinearProgressIndicator(
                              minHeight: 2,
                              color: AppColors.primary,
                            ),
                          ),
                        AppPrimaryButton(
                          text: _sending
                              ? 'Đang gửi…'
                              : _sendError != null
                              ? 'Thử gửi lại'
                              : 'Gửi báo cáo mẫu',
                          icon: Icons.flag_outlined,
                          onPressed: _picking || _sending ? null : _submitDemo,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Bản nháp chỉ giữ khi trang còn mở, chưa lưu vào thiết bị.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                            height: 1.5,
                          ),
                        ),
                        SizedBox(height: MediaQuery.paddingOf(context).bottom),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    ),
  );

  Widget _successView() => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.primary,
              size: 64,
            ),
            const SizedBox(height: 20),
            const Text(
              'Đã tiếp nhận báo cáo mẫu',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Đây là xác nhận mô phỏng. Báo cáo và hình ảnh chưa được gửi đến nhân viên hoặc máy chủ.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 24),
            Text(
              widget.poiName,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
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
            Text(_description.text.trim(), style: const TextStyle(height: 1.5)),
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

  OutlineInputBorder _inputBorder(Color color, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  Widget _photoButton(String label, IconData icon, ImageSource source) =>
      OutlinedButton.icon(
        onPressed: _picking || _photos.length >= 3 ? null : () => _pick(source),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(0, 44),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        icon: Icon(icon, size: 19),
        label: Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      );

  Widget _section(String title, String subtitle, List<Widget> children) =>
      _card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      );

  Widget _card(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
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
      foregroundColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      minimumSize: const Size(double.infinity, 48),
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    icon: const Icon(Icons.report_problem_outlined, size: 19),
    label: const Text(
      'Báo cáo sự cố',
      style: TextStyle(fontWeight: FontWeight.w700),
    ),
  );
}
