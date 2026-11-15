import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/sky_glass_control.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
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
    final clear = await showWayFloConfirmation(
      context: context,
      title: 'Xóa lịch sử tìm kiếm?',
      message: 'Xóa tất cả từ khóa tìm kiếm gần đây trên thiết bị này?',
      confirmLabel: 'Xóa tất cả',
      destructive: true,
    );
    if (clear && context.mounted) onClear();
  }

  @override
  Widget build(BuildContext context) => compact
      ? _CompactRecentSearches(
          items: items,
          onPick: onPick,
          onRemove: onRemove,
          onClear: () => _confirmClear(context),
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    compact ? 'Gần đây' : 'Tìm kiếm gần đây',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => _confirmClear(context),
                  child: const Text('Xóa tất cả'),
                ),
              ],
            ),
            Material(
              color: Theme.of(context).colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: WayFloTokens.radiusCard,
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var index = 0; index < items.length; index++) ...[
                    if (index > 0)
                      Divider(
                        height: 1,
                        indent: 52,
                        endIndent: 12,
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ListTile(
                      contentPadding: const EdgeInsets.only(left: 14, right: 4),
                      minTileHeight: 56,
                      leading: Icon(
                        Icons.history_rounded,
                        size: 22,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      title: Text(
                        items[index].queryText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      onTap: () => onPick(items[index]),
                      trailing: IconButton(
                        tooltip: 'Xóa "${items[index].queryText}"',
                        onPressed: () => onRemove(items[index]),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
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

class _CompactRecentSearches extends StatelessWidget {
  const _CompactRecentSearches({
    required this.items,
    required this.onPick,
    required this.onRemove,
    required this.onClear,
  });

  final List<RecentSearch> items;
  final ValueChanged<RecentSearch> onPick;
  final ValueChanged<RecentSearch> onRemove;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (MediaQuery.textScalerOf(context).scale(WayFloTypography.bodySize) >
          WayFloTypography.title2Size)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Gần đây', style: WayFloTypography.headline),
            TextButton(onPressed: onClear, child: const Text('Xóa tất cả')),
          ],
        )
      else
        Row(
          children: [
            Expanded(child: Text('Gần đây', style: WayFloTypography.headline)),
            TextButton(onPressed: onClear, child: const Text('Xóa tất cả')),
          ],
        ),
      const SizedBox(height: 6),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: DecoratedBox(
                  decoration: skyGlassControlSurface(),
                  child: Material(
                    color: WayFloTokens.transparent,
                    borderRadius: skyGlassPillRadius,
                    clipBehavior: Clip.antiAlias,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () => onPick(item),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: WayFloTokens.minimumTouchTarget,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: 10,
                                right: 4,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.history_rounded,
                                    size: 18,
                                    color: WayFloTokens.brandBlue,
                                  ),
                                  const SizedBox(width: 6),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 160,
                                    ),
                                    child: Text(
                                      item.queryText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: WayFloTypography.body,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          constraints: const BoxConstraints(
                            minWidth: WayFloTokens.minimumTouchTarget,
                            minHeight: WayFloTokens.minimumTouchTarget,
                          ),
                          onPressed: () => onRemove(item),
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: WayFloTokens.brandBlue,
                          ),
                          tooltip: 'Xóa ${item.queryText}',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
