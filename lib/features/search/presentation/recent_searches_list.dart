import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';

/// "Tìm kiếm gần đây" under an empty search box: tap one to search it again,
/// × removes it, the last row clears them all.
class RecentSearchesList extends StatelessWidget {
  const RecentSearchesList({
    required this.items,
    required this.onPick,
    required this.onRemove,
    required this.onClear,
    this.compact = false,
    super.key,
  });

  final List<RecentSearch> items;
  final ValueChanged<RecentSearch> onPick;
  final ValueChanged<RecentSearch> onRemove;
  final VoidCallback onClear;
  final bool compact;

  Future<void> _confirmClear(BuildContext context) async {
    final clear = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        scrollable: true,
        title: const Text('Xóa lịch sử tìm kiếm?'),
        content: const Text('Xóa các từ khóa tìm kiếm gần đây?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: WfDashColors.danger),
            child: const Text('Xóa tất cả'),
          ),
        ],
      ),
    );
    if (clear == true && context.mounted) onClear();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              compact ? 'Gần đây' : 'Tìm kiếm gần đây',
              style: const MapLabelStyle.sectionLabel(),
            ),
          ),
          TextButton(
            onPressed: () => _confirmClear(context),
            child: const Text('Xóa tất cả'),
          ),
        ],
      ),
      Material(
        color: Colors.white.withValues(alpha: .9),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var index = 0; index < items.length; index++) ...[
              if (index > 0)
                const Divider(
                  height: 1,
                  indent: 52,
                  endIndent: 12,
                  color: WfDashColors.cardBorder,
                ),
              ListTile(
                contentPadding: const EdgeInsets.only(left: 14, right: 4),
                minTileHeight: 56,
                leading: const Icon(
                  Icons.history_rounded,
                  size: 22,
                  color: WfDashColors.textSecondary,
                ),
                title: Text(
                  items[index].queryText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const MapLabelStyle.historyItem(),
                ),
                onTap: () => onPick(items[index]),
                trailing: IconButton(
                  tooltip: 'Xóa "${items[index].queryText}"',
                  onPressed: () => onRemove(items[index]),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
