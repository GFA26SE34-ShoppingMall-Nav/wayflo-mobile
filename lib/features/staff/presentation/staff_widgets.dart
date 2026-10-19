import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_feedback.dart';
import 'reference_staff_widgets.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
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
    decoration: dashScopedSurface(context),
    child: child,
  );
}

class StaffBadge extends StatelessWidget {
  const StaffBadge(this.label, {super.key, this.color = WfDashColors.primary});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => AppStatusBadge(label, color: color);
}

class StaffSection extends StatelessWidget {
  const StaffSection(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 12),
    child: LayoutBuilder(
      builder: (context, box) {
        if (trailing != null &&
            (box.maxWidth < 330 ||
                MediaQuery.textScalerOf(context).scale(14) > 20)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: WfDashType.cardTitle),
              trailing!,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: Text(title, style: WfDashType.cardTitle)),
            ?trailing,
          ],
        );
      },
    ),
  );
}

class StaffNotice extends StatelessWidget {
  const StaffNotice(this.message, {super.key, this.error = false});
  final String message;
  final bool error;
  @override
  Widget build(BuildContext context) => AppInlineNotice(message, error: error);
}

class StaffScaffold extends StatelessWidget {
  const StaffScaffold({
    super.key,
    required this.title,
    required this.child,
    this.bottom,
    this.background = 'ice-minimal-portrait.png',
  });
  final String title;
  final String background;
  final Widget child;
  final Widget? bottom;
  @override
  Widget build(BuildContext context) => DashVisitorPage(
    modern: true,
    title: title,
    background: background,
    bottom: bottom,
    child: child,
  );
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
  Widget build(BuildContext context) => DashVisitorCard(
    color: WfDashColors.tint100,
    child: Row(
      children: [
        const DiscoveryIcon(icon: Icons.apartment_outlined, size: 52),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const WfDashTextStyle.cardTitle()),
              const SizedBox(height: 6),
              Text(
                subtitle ?? 'Tòa nhà được phân công',
                style: const WfDashTextStyle.body(
                  color: WfDashColors.textSecondary,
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
      builder: (ctx) => DashVisitorTheme(
        modern: true,
        child: AlertDialog(
          backgroundColor: WfDashColors.cardBackground,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
      ),
    ) ==
    true;
