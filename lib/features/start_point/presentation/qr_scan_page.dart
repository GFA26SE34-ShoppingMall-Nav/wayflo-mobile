import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'package:wayflo_mobile/core/widgets/sheet_scroll_content.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:wayflo_mobile/features/start_point/data/qr_image_decoder.dart';
import 'package:wayflo_mobile/features/start_point/data/parse_start_point_code.dart';

typedef ScannerBuilder =
    Widget Function(BuildContext context, void Function(String raw) onCode);

typedef ImageQrReader = Future<String?> Function(Uint8List bytes);

typedef ImagePick = Future<Uint8List?> Function();

Future<Uint8List?> _pickFromGallery() async {
  final file = await ImagePicker().pickImage(source: ImageSource.gallery);
  return file?.readAsBytes();
}

class QrScanPage extends StatefulWidget {
  const QrScanPage({
    super.key,
    this.scannerBuilder,
    this.pickImage = _pickFromGallery,
    this.readImage = decodeQrFromImage,
  });

  final ScannerBuilder? scannerBuilder;
  final ImagePick pickImage;
  final ImageQrReader readImage;

  @override
  State<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<QrScanPage> {
  final _typed = TextEditingController();
  MobileScannerController? _camera;
  String? _problem;
  bool _done = false;
  bool _released = false;
  bool _readingImage = false;
  bool _manualOpen = false;

  @override
  void initState() {
    super.initState();
    if (widget.scannerBuilder == null) {
      _camera = MobileScannerController(
        formats: const [BarcodeFormat.qrCode],
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void dispose() {
    _typed.dispose();
    _releaseCamera();
    super.dispose();
  }

  void _take(String raw) {
    if (_done || _manualOpen || _readingImage) return;
    final code = parseStartPointCode(raw);
    if (code == null) {
      setState(
        () => _problem = 'Đây không phải mã QR điểm bắt đầu của WayFlo.',
      );
      return;
    }
    _done = true;
    _leave(code);
  }

  Future<void> _leave(String code) async {
    await _releaseCamera();
    if (mounted) Navigator.of(context).pop(code);
  }

  Future<void> _releaseCamera() async {
    final camera = _camera;
    if (camera == null || _released) return;
    _released = true;
    try {
      await camera.stop();
    } catch (_) {}
    await camera.dispose();
  }

  Future<void> _showManual() async {
    _manualOpen = true;
    String? problem;
    final raw = await showWayFloGlassSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: WayFloTokens.bgTint,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, update) {
          void submit() {
            if (parseStartPointCode(_typed.text) == null) {
              update(() => problem = 'Mã chưa đúng. Hãy kiểm tra lại.');
            } else {
              Navigator.pop(sheetContext, _typed.text.trim());
            }
          }

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.viewInsetsOf(context).bottom + 20,
              ),
              child: SheetScrollContent(
                header: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Mã điểm bắt đầu',
                          style: WayFloTypography.title2,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Đóng',
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                children: [
                  const Text('Nhập mã bên dưới QR tại trung tâm.'),
                  const SizedBox(height: 20),
                  TrimmedInput(
                    child: TextField(
                      key: const ValueKey('qr-code-input'),
                      controller: _typed,
                      autofocus: true,
                      textCapitalization: TextCapitalization.characters,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => submit(),
                      decoration: InputDecoration(
                        labelText: 'Mã điểm bắt đầu',
                        hintText: 'K7Q2-M9XP',
                        errorText: problem,
                        filled: true,
                        fillColor: WayFloTokens.bgPrimary,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Ví dụ: K7Q2-M9XP',
                    style: TextStyle(color: WayFloTokens.textMuted),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const ValueKey('qr-code-submit'),
                    onPressed: submit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      backgroundColor: WayFloTokens.brandBlue,
                    ),
                    child: const Text('Xác nhận'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    _manualOpen = false;
    if (raw != null && mounted) _take(raw);
  }

  Future<void> _fromPicture() async {
    if (_readingImage || _done) return;
    setState(() => _readingImage = true);
    String? raw;
    try {
      final bytes = await widget.pickImage();
      if (bytes == null || !mounted) return;
      raw = await widget.readImage(bytes);
      if (mounted && raw == null) {
        setState(() => _problem = 'Không tìm thấy mã QR trong ảnh này.');
      }
    } catch (_) {
      if (mounted) setState(() => _problem = 'Không mở được ảnh đã chọn.');
    } finally {
      if (mounted) setState(() => _readingImage = false);
    }
    if (mounted && raw != null) _take(raw);
  }

  Widget _view(BuildContext context) {
    final build = widget.scannerBuilder;
    if (build != null) return build(context, _take);
    return MobileScanner(
      controller: _camera,
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          final raw = barcode.rawValue;
          if (raw != null) {
            _take(raw);
            return;
          }
        }
      },
      errorBuilder: (context, error) => const _CameraUnavailable(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: WayFloTokens.textPrimary,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          leading: Navigator.canPop(context) ? const AppBackButton() : null,
          backgroundColor: WayFloTokens.transparent,
          surfaceTintColor: WayFloTokens.transparent,
          foregroundColor: WayFloTokens.bgPrimary,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            'Quét mã QR',
            style: TextStyle(color: WayFloTokens.bgPrimary),
          ),
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            _view(context),
            const IgnorePointer(
              child: ColoredBox(color: WayFloTokens.shadowFloating),
            ),
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 64),
                  Expanded(
                    child: Center(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final side = (box.maxWidth * .72)
                              .clamp(100.0, 260.0)
                              .clamp(0.0, box.maxHeight);
                          return SizedBox(
                            width: side,
                            height: side,
                            child: const IgnorePointer(
                              child: CustomPaint(painter: _QrCorners()),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                    child: Text(
                      _problem ?? 'Quét mã QR tại trung tâm',
                      textAlign: TextAlign.center,
                      style: WayFloTypography.headline.copyWith(
                        color: _problem == null
                            ? WayFloTokens.bgPrimary
                            : WayFloTokens.dangerBorder,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        if (_camera != null)
                          _ScanAction(
                            icon: Icons.flashlight_on_outlined,
                            label: 'Đèn pin',
                            onTap: () => _camera?.toggleTorch(),
                          ),
                        _ScanAction(
                          key: const ValueKey('qr-from-picture'),
                          icon: Icons.image_outlined,
                          label: 'Chọn ảnh',
                          onTap: _readingImage ? null : _fromPicture,
                        ),
                        _ScanAction(
                          key: const ValueKey('qr-manual-open'),
                          icon: Icons.keyboard_outlined,
                          label: 'Nhập mã',
                          onTap: _showManual,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_readingImage)
              const Center(
                child: WayFloActivityIndicator(color: WayFloTokens.bgPrimary),
              ),
          ],
        ),
      ),
    );
  }
}

class _CameraUnavailable extends StatelessWidget {
  const _CameraUnavailable();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: WayFloTokens.strongShadow,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Không mở được camera. Cho phép WayFlo dùng camera trong Cài đặt, hoặc nhập mã in dưới mã QR.',
            textAlign: TextAlign.center,
            style: TextStyle(color: WayFloTokens.bgPrimary),
          ),
        ),
      ),
    );
  }
}

class _ScanAction extends StatelessWidget {
  const _ScanAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onTap,
    style:
        OutlinedButton.styleFrom(
          foregroundColor: WayFloTokens.bgPrimary,
          backgroundColor: WayFloTokens.scrim,
          minimumSize: const Size(48, 50),
          side: const BorderSide(color: WayFloTokens.mediaLabelMuted),
          shape: const StadiumBorder(),
        ).copyWith(
          backgroundBuilder: (_, _, child) => child ?? const SizedBox.shrink(),
        ),
    icon: Icon(icon, size: 22),
    label: Text(label),
  );
}

class _QrCorners extends CustomPainter {
  const _QrCorners();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = WayFloTokens.bgPrimary
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const arm = 28.0;
    for (final offset in [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ]) {
      final dx = offset.dx == 0 ? 1.0 : -1.0;
      final dy = offset.dy == 0 ? 1.0 : -1.0;
      canvas.drawPath(
        Path()
          ..moveTo(offset.dx + dx * arm, offset.dy)
          ..lineTo(offset.dx, offset.dy)
          ..lineTo(offset.dx, offset.dy + dy * arm),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_QrCorners oldDelegate) => false;
}
