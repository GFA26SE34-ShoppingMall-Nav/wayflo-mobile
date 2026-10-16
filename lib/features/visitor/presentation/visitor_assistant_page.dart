import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';

class VisitorChatMessage {
  const VisitorChatMessage(this.text, {required this.isUser});
  final String text;
  final bool isUser;
}

typedef VisitorChatSender =
    Future<String> Function(List<VisitorChatMessage> history);

/// A sender can be injected by tests or a future real chat adapter. Production
/// intentionally stays unavailable until the backend exposes a chat API.
class VisitorAssistantPage extends StatefulWidget {
  const VisitorAssistantPage({super.key, this.sender});
  final VisitorChatSender? sender;
  @override
  State<VisitorAssistantPage> createState() => _VisitorAssistantPageState();
}

class _VisitorAssistantPageState extends State<VisitorAssistantPage> {
  static const _welcome = VisitorChatMessage(
    'Chào bạn 👋 Mình là trợ lý WayFlo. Bạn muốn mình hỗ trợ điều gì cho chuyến ghé thăm hôm nay?',
    isUser: false,
  );
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final List<VisitorChatMessage> _messages = [_welcome];
  bool _sending = false;
  String? _error;
  int _generation = 0;

  @override
  void dispose() {
    _generation++;
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        unawaited(
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  Future<void> _send({String? suggestion, bool retry = false}) async {
    if (_sending) return;
    final text = (suggestion ?? _text.text).trim();
    if (!retry && text.isEmpty) return;
    final generation = ++_generation;
    setState(() {
      if (!retry) _messages.add(VisitorChatMessage(text, isUser: true));
      _sending = true;
      _error = null;
      if (!retry) _text.clear();
    });
    _scrollDown();
    try {
      final sender = widget.sender;
      if (sender == null) throw StateError('chat API unavailable');
      final reply = await sender(List.unmodifiable(_messages));
      if (!mounted || generation != _generation) return;
      if (reply.trim().isEmpty) throw StateError('empty response');
      setState(() {
        _messages.add(VisitorChatMessage(reply, isUser: false));
        _sending = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _sending = false;
        _error = 'Chưa nhận được phản hồi. Bạn thử gửi lại nhé.';
      });
    }
    _scrollDown();
  }

  void _newChat() {
    _generation++;
    setState(() {
      _messages
        ..clear()
        ..add(_welcome);
      _sending = false;
      _error = null;
      _text.clear();
    });
  }

  @override
  Widget build(BuildContext context) => DiscoveryTheme(
    child: DiscoveryBackdrop(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.primary,
                    size: 26,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Trợ lý WayFlo',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 24,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.sender == null
                              ? 'Chưa kết nối dịch vụ trò chuyện'
                              : 'Trợ lý trực tuyến',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hội thoại mới',
                    onPressed: _newChat,
                    icon: const Icon(Icons.edit_square),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  for (final message in _messages) _bubble(message),
                  if (_messages.length == 1 && !_sending)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (widget.sender != null)
                            for (final label in [
                              'Gợi ý một buổi đi chơi',
                              'Đi cùng gia đình',
                              'Mình muốn ăn uống',
                            ])
                              ActionChip(
                                label: Text(label),
                                onPressed: () => _send(suggestion: label),
                              ),
                        ],
                      ),
                    ),
                  if (_sending)
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                  if (_error != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _send(retry: true),
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Gửi lại'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _text,
                          minLines: 1,
                          maxLines: 3,
                          maxLength: 2000,
                          textInputAction: TextInputAction.send,
                          enabled: widget.sender != null,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: widget.sender == null
                                ? 'Dịch vụ trò chuyện chưa khả dụng'
                                : 'Nhắn cho WayFlo…',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            counterText: '',
                          ),
                        ),
                      ),
                      IconButton.filled(
                        tooltip: 'Gửi tin nhắn',
                        style: IconButton.styleFrom(
                          backgroundColor: WfColors.actionPrimary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(48, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _sending || widget.sender == null
                            ? null
                            : () => _send(),
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _bubble(VisitorChatMessage message) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: message.isUser
        ? MainAxisAlignment.end
        : MainAxisAlignment.start,
    children: [
      if (!message.isUser) ...[
        const DiscoveryIcon(icon: Icons.smart_toy_outlined, size: 32),
        const SizedBox(width: 8),
      ],
      Flexible(
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.86,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: message.isUser ? WfColors.actionPrimary : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: message.isUser
                ? null
                : Border.all(color: WfColors.borderDefault),
          ),
          child: Text(
            message.text,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: message.isUser ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    ],
  );
}
