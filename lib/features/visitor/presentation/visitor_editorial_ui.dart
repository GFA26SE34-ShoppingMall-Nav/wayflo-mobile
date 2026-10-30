import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

/// Scoped editorial presentation. All copy and badges must come from API data.
class VisitorEditorialPage extends StatelessWidget {
  const VisitorEditorialPage({
    super.key,
    required this.title,
    required this.child,
    this.action,
  });
  final String title;
  final Widget child;
  final Widget? action;
  @override
  Widget build(BuildContext context) => BuildingSkyBackground(
    child: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: WfDashType.pageTitle.copyWith(
                      fontFamily: WfDashTypography.fontFamily,
                    ),
                  ),
                ),
                ?action,
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}

class VisitorEditorialCard extends StatelessWidget {
  const VisitorEditorialCard({
    super.key,
    required this.title,
    required this.onTap,
    this.imageUrl,
    this.eyebrow,
    this.location,
    this.schedule,
    this.badge,
    this.date,
  });
  final String title;
  final VoidCallback onTap;
  final String? imageUrl, eyebrow, location, schedule, badge;
  final DateTime? date;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppImageThumbnail(
                    url: imageUrl,
                    width: double.infinity,
                    height: double.infinity,
                    radius: 0,
                    decodeWidth: 960,
                    icon: date == null
                        ? Icons.local_offer_outlined
                        : Icons.event_outlined,
                  ),
                  if (badge?.isNotEmpty == true)
                    Positioned(
                      top: 12,
                      left: 12,
                      right: 12,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF26B29),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            badge!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (date != null)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'TH${date!.toLocal().month}',
                              style: const TextStyle(
                                color: Color(0xFFD34646),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${date!.toLocal().day}',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: WfDashColors.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (eyebrow?.isNotEmpty == true)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        eyebrow!,
                        style: const TextStyle(
                          fontSize: 14,
                          color: WfDashColors.textSecondary,
                        ),
                      ),
                    ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: WfDashColors.text,
                    ),
                  ),
                  if (location?.isNotEmpty == true)
                    _line(Icons.location_on_outlined, location!),
                  if (schedule?.isNotEmpty == true)
                    _line(Icons.calendar_today_outlined, schedule!),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _line(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: WfDashColors.textSecondary),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              color: WfDashColors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}
