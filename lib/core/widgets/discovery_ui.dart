import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'app_feedback.dart';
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
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainer,
    child: child,
  );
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
    padding: const EdgeInsets.all(WayFloTokens.space16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: WayFloTokens.radiusCard,
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DiscoveryIcon(icon: icon),
        const SizedBox(width: WayFloTokens.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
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
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: WayFloTokens.radiusControl,
    ),
    child: Icon(
      icon,
      size: size * .5,
      color: Theme.of(context).colorScheme.primary,
    ),
  );
}

class DiscoveryNotice extends StatelessWidget {
  const DiscoveryNotice(this.text, {super.key, this.danger = false});
  final String text;
  final bool danger;
  @override
  Widget build(BuildContext context) => AppInlineNotice(text, error: danger);
}
