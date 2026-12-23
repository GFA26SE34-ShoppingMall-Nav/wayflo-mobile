import 'dart:async';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';

class VoiceSearchDialog extends StatefulWidget {
  const VoiceSearchDialog({super.key});

  @override
  State<VoiceSearchDialog> createState() => _VoiceSearchDialogState();
}

class _VoiceSearchDialogState extends State<VoiceSearchDialog> {
  final _speech = SpeechToText();
  late final AppLifecycleListener _lifecycle;
  Timer? _deadline;
  Future<void>? _stopping;
  bool _capturing = false;
  bool _listening = false;
  String _words = '';
  String? _message;

  bool get _isOpen => mounted && ModalRoute.isCurrentOf(context) == true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (_capturing) _finish('Đã dừng nghe. Bạn có thể thử lại.');
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isOpen) unawaited(_start());
    });
  }

  Future<void> _start() async {
    setState(() {
      _listening = false;
      _message = null;
      _words = '';
    });
    try {
      await _stopping;
      if (!_isOpen) return;
      // The plugin initializes once per app. Route notifications to this session.
      _speech.statusListener = _statusChanged;
      _speech.errorListener = (_) {
        if (_capturing) _finish('Chưa nghe rõ. Bạn có thể thử lại.');
      };
      final ready = await _speech.initialize(
        onStatus: _speech.statusListener,
        onError: _speech.errorListener,
        options: [SpeechToText.androidNoBluetooth],
      );
      if (!_isOpen) return;
      if (!ready) {
        _finish(
          'Chưa dùng được micro. Hãy kiểm tra quyền micro và nhận dạng giọng nói.',
        );
        return;
      }
      final locales = await _speech.locales();
      if (!_isOpen) return;
      final vietnamese = locales.where(
        (locale) =>
            locale.localeId.split(RegExp('[-_]')).first.toLowerCase() == 'vi',
      );
      final localeId = vietnamese.firstOrNull?.localeId ?? 'vi-VN';
      _capturing = true;
      _deadline = Timer(const Duration(seconds: 16), () {
        _finish('Chưa nhận được từ khóa. Bạn có thể thử lại.');
      });
      await _speech.listen(
        onResult: (result) {
          if (_isOpen && _capturing) {
            setState(() => _words = result.recognizedWords.trim());
            if (result.finalResult && _words.isNotEmpty) _submit();
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          listenFor: const Duration(seconds: 12),
          partialResults: true,
          listenMode: ListenMode.search,
        ),
      );
    } on Exception {
      _finish('Chưa thể nhận dạng giọng nói. Bạn có thể thử lại.');
    }
  }

  void _statusChanged(String status) {
    if (!_isOpen || !_capturing) return;
    if (status == SpeechToText.listeningStatus) {
      setState(() => _listening = true);
    } else if (status == SpeechToText.doneStatus) {
      if (_words.isNotEmpty) {
        _submit();
      } else {
        _finish('Chưa nghe rõ. Bạn có thể thử lại.');
      }
    }
  }

  void _stopCapture() {
    _deadline?.cancel();
    if (!_capturing) return;
    _capturing = false;
    _stopping = _speech.cancel().catchError((Object _) {});
  }

  void _finish(String message) {
    _stopCapture();
    if (_isOpen) setState(() => _message = message);
  }

  void _submit() {
    if (!_isOpen || _words.isEmpty) return;
    _stopCapture();
    Navigator.of(context).pop(_words);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _speech.statusListener = null;
    _speech.errorListener = null;
    _stopCapture();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope<String>(
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) _stopCapture();
    },
    child: WayFloGlassFrame(
      child: Padding(
        padding: const EdgeInsets.all(WayFloTokens.space24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.mic_none_rounded,
                color: WayFloTokens.brandBlue,
                size: 36,
              ),
              const SizedBox(height: WayFloTokens.space12),
              const Text(
                'Tìm bằng giọng nói',
                style: WayFloTypography.headline,
              ),
              const SizedBox(height: WayFloTokens.space8),
              if (_message == null && !_listening)
                const WayFloLoading(label: 'Đang mở micro…')
              else
                Text(
                  _words.isNotEmpty ? _words : _message ?? 'Đang nghe…',
                  textAlign: TextAlign.center,
                  style: WayFloTypography.body,
                ),
              const SizedBox(height: WayFloTokens.space12),
              Wrap(
                spacing: WayFloTokens.space8,
                alignment: WrapAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Hủy'),
                  ),
                  if (_words.isNotEmpty)
                    FilledButton(
                      onPressed: _submit,
                      child: const Text('Tìm kiếm'),
                    )
                  else if (_message != null)
                    FilledButton(
                      onPressed: _start,
                      child: const Text('Thử lại'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
