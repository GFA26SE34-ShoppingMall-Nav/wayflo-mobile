import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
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

  @override
  Widget build(BuildContext context) {
    if (compact) return _compactList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Tìm kiếm gần đây', style: WfDashTextStyle.cardTitle()),
            TextButton(onPressed: onClear, child: const Text('Xóa tất cả')),
          ],
        ),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFE2EBFB)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.only(left: 16, right: 8),
                minVerticalPadding: 12,
                leading: const Icon(
                  Icons.history_rounded,
                  color: WfDashColors.textSecondary,
                ),
                title: Text(
                  item.queryText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => onPick(item),
                trailing: IconButton(
                  tooltip: 'Xóa "${item.queryText}"',
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: () => onRemove(item),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _compactList() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Expanded(
            child: Text(
              'Gần đây',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: WfDashColors.text,
              ),
            ),
          ),
          TextButton(onPressed: onClear, child: const Text('Xóa tất cả')),
        ],
      ),
      for (var index = 0; index < items.length; index++) ...[
        Material(
          color: Colors.transparent,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            minTileHeight: 64,
            horizontalTitleGap: 12,
            leading: const Icon(
              Icons.history_rounded,
              size: 22,
              color: WfDashColors.textSecondary,
            ),
            title: Text(
              items[index].queryText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                height: 1.4,
                  fontWeight: FontWeight.w400,
                color: WfDashColors.text,
              ),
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
        ),
        if (index < items.length - 1)
          const Divider(height: 1, color: WfDashColors.cardBorder),
      ],
    ],
  );
}
