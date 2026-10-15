import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import '../data/staff_source.dart';

class ReferenceStaffBuilding extends StatelessWidget {
  const ReferenceStaffBuilding({
    super.key,
    required this.name,
    this.imageUrl,
    required this.onTap,
  });
  final String name;
  final String? imageUrl;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ReferenceSurface(
    radius: 20,
    color: ReferenceStyle.soft,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ReferenceMedia(
            url: imageUrl,
            icon: Icons.apartment_outlined,
            width: 84,
            height: 76,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: ReferenceStyle.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tòa nhà đang phụ trách',
                  style: TextStyle(fontSize: 12, color: ReferenceStyle.muted),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: ReferenceStyle.blue,
            size: 20,
          ),
        ],
      ),
    ),
  );
}

class ReferenceShiftCard extends StatelessWidget {
  const ReferenceShiftCard({
    super.key,
    required this.shift,
    required this.onTap,
    this.action,
  });
  final StaffShift shift;
  final VoidCallback onTap;
  final Widget? action;
  String _time(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  String _date(DateTime value) => '${value.day}/${value.month}/${value.year}';
  @override
  Widget build(BuildContext context) {
    final active = shift.canComplete || shift.status == 'COMPLETED';
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFE4F9EF) : const Color(0xFFFFF5E6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.schedule_rounded,
            size: 13,
            color: active ? const Color(0xFF059669) : const Color(0xFFEA880E),
          ),
          const SizedBox(width: 4),
          Text(
            shift.statusLabel,
            style: TextStyle(
              fontSize: 12,
              color: active ? const Color(0xFF059669) : const Color(0xFFB86A08),
            ),
          ),
        ],
      ),
    );
    final narrow =
        MediaQuery.sizeOf(context).width < 350 ||
        MediaQuery.textScalerOf(context).scale(12) > 15;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ReferenceSurface(
        radius: 20,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: ReferenceStyle.soft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      shift.start.hour < 12
                          ? Icons.light_mode_outlined
                          : Icons.nights_stay_outlined,
                      size: 23,
                      color: ReferenceStyle.blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shift.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: ReferenceStyle.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_time(shift.start)} – ${_time(shift.end)}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: ReferenceStyle.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_date(shift.start)}${_date(shift.start) != _date(shift.end) ? ' → ${_date(shift.end)}' : ''}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: ReferenceStyle.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!narrow) badge,
                ],
              ),
              if (narrow) ...[const SizedBox(height: 10), badge],
              if (shift.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: ReferenceStyle.soft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.notes_rounded,
                        color: ReferenceStyle.blue,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          shift.notes,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: ReferenceStyle.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (action != null) ...[const SizedBox(height: 14), action!],
            ],
          ),
        ),
      ),
    );
  }
}

class ReferenceStaffRow extends StatelessWidget {
  const ReferenceStaffRow({
    super.key,
    required this.title,
    this.subtitle,
    this.onTap,
  });
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: ReferenceSurface(
      radius: 20,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(
              Icons.assignment_outlined,
              color: ReferenceStyle.blue,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: ReferenceStyle.ink,
                    ),
                  ),
                  if (subtitle?.isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: ReferenceStyle.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: ReferenceStyle.muted,
            ),
          ],
        ),
      ),
    ),
  );
}

class ReferenceOperationTile extends StatelessWidget {
  const ReferenceOperationTile({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.danger = false,
  });
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) => ReferenceSurface(
    radius: 20,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 26,
            color: danger ? const Color(0xFFDC2626) : ReferenceStyle.blue,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: ReferenceStyle.ink,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 14,
                color: ReferenceStyle.muted,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
