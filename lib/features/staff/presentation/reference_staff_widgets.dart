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
  Widget build(BuildContext context) => StaffOverviewSurface(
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
    final color = shift.wasAutoCompleted
        ? WfDashSemantic.warningText
        : switch (shift.status) {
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
      child: StaffOverviewSurface(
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
              if (shift.displayNotes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          shift.displayNotes,
                          style: const WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (shift.wasAutoCompleted) ...[
                const SizedBox(height: 12),
                const Text(
                  'Ca quá giờ, hệ thống đã đóng.',
                  style: WfDashTextStyle.body(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ],
              if (action == null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: onTap,
                    child: const Text('Xem chi tiết'),
                  ),
                ),
              if (action != null) ...[const SizedBox(height: 14), action!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared solid Visitor-style surface, without changing the staff backdrop.
class StaffOverviewSurface extends StatelessWidget {
  const StaffOverviewSurface({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFC8DAFF)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x181A4C96),
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? child : InkWell(onTap: onTap, child: child),
    ),
  );
}

class StaffOverviewAction extends StatelessWidget {
  const StaffOverviewAction({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: WfDashColors.primary, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const WfDashTextStyle.button(color: WfDashColors.text),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: const WfDashTextStyle.body(
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.chevron_right_rounded,
            color: WfDashColors.textSecondary,
          ),
        ],
      ),
    ),
  );
}

class StaffShiftIcon extends StatelessWidget {
  const StaffShiftIcon(this.type, {super.key});
  final String type;
  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: const Color(0xFFEAF4FF),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(
      switch (type) {
        'AFTERNOON' => Icons.wb_twilight,
        'NIGHT' => Icons.nightlight_round,
        _ => Icons.wb_sunny_outlined,
      },
      color: type == 'AFTERNOON'
          ? const Color(0xFFFFA23A)
          : WfDashColors.primary,
      size: 26,
    ),
  );
}

class StaffScheduleCard extends StatelessWidget {
  const StaffScheduleCard({
    super.key,
    required this.shift,
    required this.onTap,
  });
  final StaffShift shift;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final actionable = shift.canStart || shift.canComplete;
    final color = shift.wasAutoCompleted
        ? WfDashSemantic.warningText
        : switch (shift.status) {
            'SCHEDULED' => WfDashColors.primary,
            'IN_PROGRESS' || 'COMPLETED' => WfDashColors.success,
            'NO_SHOW' => WfDashColors.danger,
            _ => WfDashColors.textSecondary,
          };
    final large = MediaQuery.textScalerOf(context).scale(14) > 18;
    final badge = AppStatusBadge(shift.statusLabel, color: color);
    String time(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    String date(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: StaffOverviewSurface(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  StaffShiftIcon(shift.type),
                  const SizedBox(width: 12),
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
                          '${date(shift.start)}${date(shift.start) != date(shift.end) ? ' → ${date(shift.end)}' : ''}',
                          style: const WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!large) ...[const SizedBox(width: 8), badge],
                ],
              ),
              if (large) ...[
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerLeft, child: badge),
              ],
              const SizedBox(height: 16),
              Text(
                '${time(shift.start)} – ${time(shift.end)}',
                style: const TextStyle(
                  fontFamily: WfDashTypography.fontFamily,
                  fontSize: 20,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: WfDashColors.text,
                ),
              ),
              if (shift.wasAutoCompleted) ...[
                const SizedBox(height: 10),
                const Text(
                  'Ca quá giờ, hệ thống đã đóng.',
                  style: WfDashTextStyle.body(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ] else if (shift.displayNotes.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  shift.displayNotes,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const WfDashTextStyle.body(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (actionable)
                OutlinedButton(
                  onPressed: onTap,
                  child: const Text('Xem ca trực'),
                )
              else
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: onTap,
                    child: const Text('Xem chi tiết'),
                  ),
                ),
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
