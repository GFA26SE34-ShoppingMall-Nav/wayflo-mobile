import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/search/data/utility_group.dart';
import 'package:wayflo_mobile/features/search/presentation/amenity_icon.dart';
export 'package:wayflo_mobile/features/search/presentation/amenity_icon.dart'
    show utilityIcon;
import 'store_catalog_backdrop.dart';

class UtilityGroupRow extends StatelessWidget {
  const UtilityGroupRow({
    super.key,
    required this.group,
    required this.onTap,
    this.complete = true,
    this.floorSelected = false,
  });
  final UtilityGroup group;
  final VoidCallback onTap;
  final bool complete, floorSelected;

  @override
  Widget build(BuildContext context) => FlowPoiRow(
    catalog: true,
    useIcon: true,
    icon: utilityIcon(group.kind),
    title: group.name,
    subtitle: !complete
        ? 'Đang tải vị trí…'
        : floorSelected
        ? '${group.items.length} vị trí'
        : group.floorIds.isEmpty
        ? '${group.items.length} vị trí · Chưa cập nhật tầng'
        : 'Có ở ${group.floorIds.length} tầng',
    onTap: onTap,
  );
}

/// Returns the original results on the chosen floor, never synthetic places.
class UtilityFloorPage extends StatelessWidget {
  const UtilityFloorPage({
    super.key,
    required this.group,
    required this.buildingName,
    required this.floorOrder,
  });
  final UtilityGroup group;
  final String buildingName;
  final List<String> floorOrder;

  @override
  Widget build(BuildContext context) {
    final floors = <String?>[
      ...floorOrder.where(group.floorIds.contains),
      ...group.floorIds.where((id) => !floorOrder.contains(id)),
      if (group.items.any((i) => i.floorId == null)) null,
    ];
    return DashVisitorTheme(
      child: StoreCatalogBackdrop(
        child: Scaffold(
          backgroundColor: WayFloTokens.transparent,
          appBar: AppBar(
            toolbarHeight:
                MediaQuery.textScalerOf(
                      context,
                    ).scale(WayFloTypography.title1Size) *
                    WayFloTypography.title1.height! +
                WayFloTokens.space16,
            backgroundColor: WayFloTokens.transparent,
            scrolledUnderElevation: 0,
            leading: const AppBackButton(),
            title: Text(group.name, style: WayFloTypography.title1),
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.all(WayFloTokens.space16),
              children: [
                Text(
                  buildingName,
                  style: WayFloTypography.body.copyWith(
                    color: WayFloTokens.textSecondary,
                  ),
                ),
                const SizedBox(height: WayFloTokens.space24),
                Text('Chọn tầng để xem vị trí', style: WayFloTypography.body),
                const SizedBox(height: WayFloTokens.space16),
                for (final id in floors) ...[
                  FlowPoiRow(
                    key: ValueKey('utility-floor:$id'),
                    catalog: true,
                    useIcon: true,
                    icon: utilityIcon(group.kind),
                    title:
                        group.items
                            .where((i) => i.floorId == id)
                            .map((i) => i.floorName)
                            .whereType<String>()
                            .where((s) => s.trim().isNotEmpty)
                            .firstOrNull ??
                        'Chưa cập nhật tầng',
                    subtitle:
                        '${group.items.where((i) => i.floorId == id).length} vị trí',
                    onTap: () => Navigator.pop(
                      context,
                      group.items.where((i) => i.floorId == id).toList(),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(
                      left:
                          WayFloTokens.space40 +
                          WayFloTokens.space16 +
                          WayFloTokens.space12,
                    ),
                    child: Divider(height: 1, color: WayFloTokens.borderSubtle),
                  ),
                ],
                const SizedBox(height: WayFloTokens.space24),
                TextButton.icon(
                  onPressed: () => Navigator.pop(context, group.items),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Xem tất cả trên bản đồ'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
