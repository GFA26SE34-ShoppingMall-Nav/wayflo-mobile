import 'package:flutter/material.dart';
import 'reference_staff_widgets.dart';
import 'package:wayflo_mobile/core/widgets/sky_mobile_page.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/theme/app_ui.dart';
import 'package:wayflo_mobile/features/staff/data/staff_source.dart';

String staffDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
String staffTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
String shiftSchedule(StaffShift s) =>
    '${staffDate(s.start)} · ${staffTime(s.start)} – ${staffTime(s.end)}${staffDate(s.start) != staffDate(s.end) ? ' (${staffDate(s.end)})' : ''}';
String staffError(Object e) => e is StaffApiException
    ? e.message
    : 'Chưa tải được dữ liệu. Vui lòng thử lại.';

class StaffCard extends StatelessWidget {
  const StaffCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: WfColors.borderDefault),
      boxShadow: const [
        BoxShadow(
          color: Color(0x06101B3B),
          blurRadius: 16,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}

class StaffBadge extends StatelessWidget {
  const StaffBadge(this.label, {super.key, this.color = AppColors.primary});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

class StaffSection extends StatelessWidget {
  const StaffSection(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class StaffNotice extends StatelessWidget {
  const StaffNotice(this.message, {super.key, this.error = false});
  final String message;
  final bool error;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: error
          ? AppColors.error.withValues(alpha: .06)
          : AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppUi.controlRadius),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          error ? Icons.error_outline : Icons.info_outline,
          size: 18,
          color: error ? AppColors.error : AppColors.primary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              height: 1.5,
              fontSize: 12,
              color: error ? AppColors.error : AppColors.primary,
            ),
          ),
        ),
      ],
    ),
  );
}

class StaffScaffold extends StatelessWidget {
  const StaffScaffold({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      SkyMobilePage(title: title, child: child);
}

class StaffShiftTile extends StatelessWidget {
  const StaffShiftTile({super.key, required this.shift, required this.onTap});
  final StaffShift shift;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) =>
      ReferenceShiftCard(shift: shift, onTap: onTap);
}

class StaffBuildingContext extends StatelessWidget {
  const StaffBuildingContext({super.key, required this.name, this.subtitle});
  final String name;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => SkyCard(
    color: WfColors.backgroundSubtle,
    child: Row(
      children: [
        const DiscoveryIcon(icon: Icons.apartment_outlined, size: 52),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle ?? 'Tòa nhà được phân công',
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: WfColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Future<bool> staffConfirm(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    ) ==
    true;
