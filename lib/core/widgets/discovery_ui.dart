import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'continuous_page_background.dart';
import 'app_feedback.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';
export 'package:wayflo_mobile/app/theme/wayflo_design_tokens.dart';

/// Shared, scoped styling for discovery screens; does not alter API or viewers.
class DiscoveryTheme extends StatelessWidget {
  const DiscoveryTheme({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Preserve the page-specific artwork inherited from the active dashboard.
    return DashVisitorScope.active(context)
        ? child
        : DashVisitorTheme(child: child);
  }
}

class DiscoveryBackdrop extends StatelessWidget {
  const DiscoveryBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ContinuousPageBackground.active(context)
      ? child
      : DashVisitorScope.active(context)
      ? DashVisitorBackdrop(child: child)
      : SkyBackdrop(child: child);
}

class DiscoveryBanner extends StatelessWidget {
  const DiscoveryBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
  });
  final String title, subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(DashVisitorScope.active(context) ? 16 : 20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(WfDashRadius.base),
      gradient: const LinearGradient(
        colors: [WfDashColors.tint100, WfDashColors.tint200],
      ),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: DashVisitorScope.active(context)
                    ? WfDashType.cardTitle
                    : WfDashType.cardTitle,
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: DashVisitorScope.active(context)
                    ? WfDashType.body
                    : WfDashType.caption,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class DiscoveryIcon extends StatelessWidget {
  const DiscoveryIcon({super.key, required this.icon, this.size = 44});
  final IconData icon;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: WfDashColors.tint100,
      borderRadius: BorderRadius.circular(WfDashRadius.base),
    ),
    child: Icon(icon, size: size * .5, color: WfDashColors.primary),
  );
}

class DiscoveryNotice extends StatelessWidget {
  const DiscoveryNotice(this.text, {super.key, this.danger = false});
  final String text;
  final bool danger;
  @override
  Widget build(BuildContext context) => AppInlineNotice(text, error: danger);
}
