import 'dart:typed_data';

import 'package:flutter/material.dart';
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
    if (_done) return;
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

  void _submitTyped() => _take(_typed.text);

  Future<void> _fromPicture() async {
    final Uint8List? bytes;
    try {
      bytes = await widget.pickImage();
    } catch (_) {
      if (mounted) setState(() => _problem = 'Không mở được ảnh đã chọn.');
      return;
    }
    if (bytes == null || !mounted) return;
    final raw = await widget.readImage(bytes);
    if (!mounted) return;
    if (raw == null) {
      setState(() => _problem = 'Không tìm thấy mã QR trong ảnh này.');
      return;
    }
    _take(raw);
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quét mã QR'),
        actions: [
          if (_camera != null)
            IconButton(
              tooltip: 'Bật / tắt đèn flash',
              icon: const Icon(Icons.flashlight_on_rounded),
              onPressed: () => _camera?.toggleTorch(),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _view(context),
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 16,
                  child: Text(
                    _problem ?? 'Đưa mã QR dán trong tòa nhà vào khung.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _problem == null
                          ? Colors.white
                          : Colors.red.shade200,
                      fontWeight: FontWeight.w600,
                      shadows: const [Shadow(blurRadius: 6)],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const ValueKey('qr-from-picture'),
                      onPressed: _fromPicture,
                      icon: const Icon(Icons.image_outlined),
                      label: const Text('Chọn ảnh có mã QR'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('qr-code-input'),
                          controller: _typed,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submitTyped(),
                          decoration: const InputDecoration(
                            labelText: 'Hoặc nhập mã',
                            hintText: 'K7Q2-M9XP',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        key: const ValueKey('qr-code-submit'),
                        onPressed: _submitTyped,
                        child: const Text('Dùng mã'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraUnavailable extends StatelessWidget {
  const _CameraUnavailable();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Colors.black87,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Không mở được camera. Cho phép WayFlo dùng camera trong Cài đặt, hoặc nhập mã in dưới mã QR.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white),
          ),
        ),
      ),
    );
  }
}
