import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/core/widgets/place_detail_primitives.dart';
import 'package:wayflo_mobile/features/search/presentation/amenity_icon.dart';
import 'poi_detail_sheet.dart';

/// Shares the POI sheet's drag, entrance, dismissal and route action patterns.
class AmenitySheet extends StatelessWidget {
  const AmenitySheet({
    super.key,
    required this.kind,
    required this.name,
    required this.floorTitle,
    required this.onClose,
    required this.onDirections,
    this.buildingName,
    this.note,
    this.internalLift = false,
  });

  final String? kind;
  final String name;
  final String floorTitle;
  final String? buildingName;
  final String? note;
  final bool internalLift;
  final VoidCallback onClose;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final location = [
        buildingName,
        floorTitle,
      ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final rest =
          ((290 +
                      (internalLift ? 70 : 0) +
                      ((note ?? '').isNotEmpty ? 60 : 0)) *
                  scale /
                  bounds.maxHeight)
              .clamp(.35, .85);
      return PoiDetailSheet(
        name: name,
        floorTitle: floorTitle,
        now: DateTime.now(),
        onClose: onClose,
        onDirections: onDirections,
        restingSize: rest,
        contentBuilder: (context, scroll) => Material(
          color: WayFloTokens.bgTint,
          borderRadius: WayFloTokens.radiusSheet,
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const Positioned.fill(child: IndoorMapSheetBackground()),
              SafeArea(
                top: false,
                child: ListView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    const Center(child: AppSheetHandle()),
                    const SizedBox(height: WayFloTokens.space12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: WayFloTokens.mapControlSize,
                          height: WayFloTokens.mapControlSize,
                          decoration: BoxDecoration(
                            color: WayFloTokens.selectedFill,
                            borderRadius: WayFloTokens.radiusControl,
                          ),
                          child: Icon(
                            amenityIcon(kind),
                            color: WayFloTokens.brandBlue,
                          ),
                        ),
                        const SizedBox(width: WayFloTokens.space12),
                        Expanded(
                          child: Text(
                            name,
                            key: const ValueKey('amenity-name'),
                            style: WayFloTypography.title1,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Đóng',
                          onPressed: onClose,
                          icon: const Icon(
                            Icons.close_rounded,
                            color: WayFloTokens.brandBlue,
                          ),
                        ),
                      ],
                    ),
                    if (location.isNotEmpty) ...[
                      const SizedBox(height: WayFloTokens.space12),
                      PlaceDetailInformationRow(
                        icon: Icons.location_on_outlined,
                        text: location,
                      ),
                    ],
                    if (internalLift) ...[
                      const SizedBox(height: WayFloTokens.space12),
                      const PlaceDetailInformationRow(
                        key: ValueKey('amenity-internal'),
                        icon: Icons.info_outline_rounded,
                        iconColor: WayFloTokens.brandBlue,
                        text:
                            'Thang nội bộ: lộ trình không đi thang này lên xuống tầng.',
                      ),
                    ],
                    if ((note ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: WayFloTokens.space12),
                      PlaceDetailInformationRow(
                        key: const ValueKey('amenity-note'),
                        icon: Icons.info_outline_rounded,
                        text: note!.trim(),
                      ),
                    ],
                    const SizedBox(height: WayFloTokens.space20),
                    WayFloButton(
                      key: const ValueKey('amenity-directions'),
                      label: 'Chỉ đường',
                      icon: Icons.near_me_outlined,
                      onPressed: onDirections,
                      shape: RoundedRectangleBorder(
                        borderRadius: WayFloTokens.radiusControl,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
