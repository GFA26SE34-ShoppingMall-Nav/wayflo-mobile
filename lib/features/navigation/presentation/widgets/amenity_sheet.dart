import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/nav_theme.dart';
import 'package:wayflo_mobile/features/search/presentation/amenity_icon.dart';

/// A restroom, baby care room, info desk or lift picked on the map or in the
/// search: what it is, where, the note people wrote, and the way there.
class AmenitySheet extends StatelessWidget {
  const AmenitySheet({
    super.key,
    required this.kind,
    required this.name,
    required this.floorTitle,
    required this.onClose,
    required this.onDirections,
    this.note,
    this.internalLift = false,
  });

  /// RESTROOM, ACCESSIBLE_RESTROOM, BABY_CARE, INFO_DESK, ATM, ELEVATOR,
  /// ESCALATOR or STAIRS.
  final String? kind;
  final String name;
  final String floorTitle;
  final String? note;

  /// A lift routes do not ride between floors: it is only walked to.
  final bool internalLift;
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
                  Icon(amenityIcon(kind), color: NavColors.blue),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name,
                      key: const ValueKey('amenity-name'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: NavColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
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
              if (internalLift)
                const _Note(
                  key: ValueKey('amenity-internal'),
                  text:
                      'Thang nội bộ: lộ trình không đi thang này lên xuống tầng.',
                  color: NavColors.amber,
                ),
              if ((note ?? '').isNotEmpty)
                _Note(
                  key: const ValueKey('amenity-note'),
                  text: note!,
                  color: NavColors.blue,
                ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('amenity-directions'),
                  onPressed: onDirections,
                  icon: const Icon(Icons.directions_walk_rounded),
                  label: const Text('Chỉ đường đến đây'),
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

class _Note extends StatelessWidget {
  const _Note({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
