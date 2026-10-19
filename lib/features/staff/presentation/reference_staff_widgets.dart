import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_feedback.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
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
    radius: WfDashRadius.base,
    featured: false,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(WfDashSpace.cardPadding),
      child: Row(
        children: [
          AppImageThumbnail(
            url: imageUrl,
            icon: Icons.apartment_outlined,
            width: 56,
            height: 56,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const WfDashTextStyle.cardTitle(
                    color: WfDashColors.text,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Tòa nhà đang phụ trách',
                  style: WfDashTextStyle.caption(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: WfDashColors.primary,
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
    final color = switch (shift.status) {
      'IN_PROGRESS' => WfDashColors.success,
      'SCHEDULED' => WfDashSemantic.warningText,
      'NO_SHOW' => WfDashColors.danger,
      _ => WfDashColors.textSecondary,
    };
    final badge = AppStatusBadge(shift.statusLabel, color: color);
    final narrow =
        MediaQuery.sizeOf(context).width < 350 ||
        MediaQuery.textScalerOf(context).scale(12) > 15;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ReferenceSurface(
        radius: WfDashRadius.base,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          shift.title,
                          style: const WfDashTextStyle.cardTitle(
                            color: WfDashColors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_time(shift.start)} – ${_time(shift.end)}',
                          style: const WfDashTextStyle.body(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_date(shift.start)}${_date(shift.start) != _date(shift.end) ? ' → ${_date(shift.end)}' : ''}',
                          style: const WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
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
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          shift.notes,
                          style: const WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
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
      radius: WfDashRadius.base,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(WfDashSpace.cardPadding),
        child: Row(
          children: [
            const Icon(
              Icons.assignment_outlined,
              color: WfDashColors.primary,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const WfDashTextStyle.button(
                      color: WfDashColors.text,
                    ),
                  ),
                  if (subtitle?.isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const WfDashTextStyle.body(
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: WfDashColors.textSecondary,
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
    radius: WfDashRadius.base,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(WfDashSpace.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 26,
            color: danger ? WfDashColors.danger : WfDashColors.primary,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const WfDashTextStyle.button(color: WfDashColors.text),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 14,
                color: WfDashColors.textSecondary,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
