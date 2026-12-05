import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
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
  String _query = '';

  Future<List<AssistantConversationSummary>> _load() =>
      widget.source.conversations();

  void _retry() => setState(() => _list = _load());

  String _dayLabel(DateTime? when, DateTime now) {
    if (when == null) return 'Trước đây';
    final local = when.toLocal();
    if (DateUtils.isSameDay(local, now)) return 'Hôm nay';
    if (DateUtils.isSameDay(
      local,
      DateTime(now.year, now.month, now.day - 1),
    )) {
      return 'Hôm qua';
    }
    return '${local.day}/${local.month}/${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final now = (widget.now ?? DateTime.now)().toLocal();
    final stackedTime =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(16) > 22;
    return ContinuousPageBackground(
      force: true,
      child: Scaffold(
        backgroundColor: WayFloTokens.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: WayFloTokens.pageInset,
                  vertical: WayFloTokens.space8,
                ),
                child: Row(
                  children: [
                    const AppBackButton(),
                    const Expanded(
                      child: Text(
                        'Lịch sử trò chuyện',
                        textAlign: TextAlign.center,
                        style: WayFloTypography.headline,
                      ),
                    ),
                    const SizedBox(width: WayFloTokens.mapControlSize),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(WayFloTokens.pageInset),
                child: WayFloSearchField(
                  hint: 'Tìm cuộc trò chuyện',
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                ),
              ),
              Expanded(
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
                    final conversations =
                        (snapshot.data ??
                                const <AssistantConversationSummary>[])
                            .where(
                              (item) => '${item.title} ${item.preview}'
                                  .toLowerCase()
                                  .contains(_query),
                            )
                            .toList()
                          ..sort(
                            (a, b) => (b.updatedAt ?? DateTime(1970)).compareTo(
                              a.updatedAt ?? DateTime(1970),
                            ),
                          );
                    if (conversations.isEmpty) {
                      return _Message(
                        icon: Icons.forum_outlined,
                        text: _query.isEmpty
                            ? 'Bạn chưa có cuộc trò chuyện nào với trợ lý.'
                            : 'Không tìm thấy cuộc trò chuyện phù hợp.',
                      );
                    }
                    final groups =
                        <String, List<AssistantConversationSummary>>{};
                    for (final item in conversations) {
                      (groups[_dayLabel(item.updatedAt, now)] ??= []).add(item);
                    }
                    return ListView(
                      padding: const EdgeInsets.symmetric(
                        vertical: WayFloTokens.space8,
                      ),
                      children: [
                        for (final entry in groups.entries) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: WayFloTokens.space20,
                              vertical: WayFloTokens.space12,
                            ),
                            child: Text(
                              entry.key,
                              style: WayFloTypography.headline,
                            ),
                          ),
                          WayFloGroupedSection(
                            children: [
                              for (final item in entry.value)
                                WayFloListRow(
                                  icon: Icons.chat_bubble_outline_rounded,
                                  title: item.title,
                                  subtitle: [
                                    if (item.preview.isNotEmpty) item.preview,
                                    if (stackedTime && item.updatedAt != null)
                                      conversationTimeText(
                                        item.updatedAt!,
                                        now,
                                      ),
                                  ].join('\n'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (item.updatedAt != null &&
                                          !stackedTime)
                                        Text(
                                          conversationTimeText(
                                            item.updatedAt!,
                                            now,
                                          ).split(' ').last,
                                          style: WayFloTypography.caption,
                                        ),
                                      const SizedBox(
                                        width: WayFloTokens.space8,
                                      ),
                                      const Icon(
                                        Icons.chevron_right,
                                        color: WayFloTokens.brandBlue,
                                      ),
                                    ],
                                  ),
                                  onTap: () => Navigator.of(context).pop(item),
                                ),
                            ],
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(WayFloTokens.pageInset),
                child: WayFloButton(
                  label: 'Cuộc trò chuyện mới',
                  icon: Icons.add_comment_outlined,
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ),
            ],
          ),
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
    child: SingleChildScrollView(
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
