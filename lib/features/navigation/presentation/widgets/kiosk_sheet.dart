import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/nav_theme.dart';

class KioskSheet extends StatelessWidget {
  const KioskSheet({
    super.key,
    required this.name,
    required this.floorTitle,
    required this.onClose,
    required this.onDirections,
    this.note,
  });

  final String name;
  final String floorTitle;

  final String? note;
  final VoidCallback onClose;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: NavPanel(
        maxHeight: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.qr_code_2_outlined, color: NavColors.blue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name,
                      key: const ValueKey('kiosk-name'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: NavColors.ink,
                        fontSize: WayFloTypography.cardTitleSize,
                        fontWeight: WayFloTypography.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: onClose,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              if (floorTitle.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 34),
                  child: Text(
                    floorTitle,
                    style: const TextStyle(color: NavColors.muted),
                  ),
                ),
              if (note != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    key: const ValueKey('kiosk-note'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: NavColors.amber.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: NavColors.amber,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$note. Bạn vẫn có thể đi tới đây nhưng kiosk chưa dùng được.',
                            style: const TextStyle(
                              color: NavColors.amber,
                              fontSize: WayFloTypography.footnoteSize,
                              fontWeight: WayFloTypography.semibold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              const Text(
                'Xem lộ trình đến kiosk này.',
                style: TextStyle(
                  color: NavColors.muted,
                  fontSize: WayFloTypography.compactBodySize,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('kiosk-directions'),
                  onPressed: onDirections,
                  icon: const Icon(Icons.directions_walk_rounded),
                  label: const Text('Chỉ đường đến kiosk'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: onClose,
                  child: const Text('Đóng'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
