import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';

/// "Hôm nay 14:05", "Hôm qua 09:30", "16/10 18:20".
String conversationTimeText(DateTime when, DateTime now) {
  final local = when.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  final clock = '${two(local.hour)}:${two(local.minute)}';
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  final days = today.difference(day).inDays;
  if (days == 0) return 'Hôm nay $clock';
  if (days == 1) return 'Hôm qua $clock';
  return '${two(local.day)}/${two(local.month)} $clock';
}

/// The visitor's earlier conversations with the assistant; picking one returns it to the chat.
class AssistantHistoryPage extends StatefulWidget {
  const AssistantHistoryPage({super.key, required this.source, this.now});

  final AssistantSource source;

  /// "Now" for the times shown (a test fixes it).
  final DateTime Function()? now;

  @override
  State<AssistantHistoryPage> createState() => _AssistantHistoryPageState();
}

class _AssistantHistoryPageState extends State<AssistantHistoryPage> {
  late Future<List<AssistantConversationSummary>> _list = _load();

  Future<List<AssistantConversationSummary>> _load() =>
      widget.source.conversations();

  void _retry() => setState(() => _list = _load());

  @override
  Widget build(BuildContext context) {
    final now = (widget.now ?? DateTime.now)();
    return VisitorFlowScaffold(
      appBar: AppBar(
        leading: Navigator.canPop(context) ? const AppBackButton() : null,
        title: const Text('Lịch sử trò chuyện'),
      ),
      body: ColoredBox(
        color: Colors.transparent,
        child: FutureBuilder<List<AssistantConversationSummary>>(
          future: _list,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: WayFloLoading(label: 'Đang tải lịch sử…'),
              );
            }
            if (snapshot.hasError) {
              final error = snapshot.error;
              return _Message(
                icon: Icons.cloud_off_rounded,
                text: error is AppException
                    ? error.message
                    : 'Chưa tải được các cuộc trò chuyện. Bạn thử lại nhé.',
                action: TextButton(
                  onPressed: _retry,
                  child: const Text('Thử lại'),
                ),
              );
            }
            final conversations = snapshot.data ?? const [];
            if (conversations.isEmpty) {
              return const _Message(
                icon: Icons.forum_outlined,
                text: 'Bạn chưa có cuộc trò chuyện nào với trợ lý.',
              );
            }
            return ListView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              children: [
                WayFloGroupedSection(
                  title: 'Gần đây',
                  children: [
                    for (final conversation in conversations)
                      WayFloListRow(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: conversation.title,
                        subtitle: conversation.preview.isEmpty
                            ? null
                            : conversation.preview,
                        trailing: conversation.updatedAt == null
                            ? null
                            : Text(
                                conversationTimeText(
                                  conversation.updatedAt!,
                                  now,
                                ),
                                style: WayFloTypography.caption,
                                textAlign: TextAlign.end,
                              ),
                        onTap: () => Navigator.of(context).pop(conversation),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: WayFloTokens.textSecondary),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: WayFloTypography.body.copyWith(
              color: WayFloTokens.textSecondary,
            ),
          ),
          ?action,
        ],
      ),
    ),
  );
}
