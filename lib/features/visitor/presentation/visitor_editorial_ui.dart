import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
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
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainerLowest,
    child: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(title, style: WayFloTypography.largeTitle),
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
    this.eventFeed = false,
  });
  final String title;
  final VoidCallback onTap;
  final String? imageUrl, eyebrow, location, schedule, badge;
  final DateTime? date;
  final bool eventFeed;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Material(
      color: eventFeed
          ? WayFloTokens.transparent
          : Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusCard,
        side: eventFeed
            ? BorderSide.none
            : BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: eventFeed ? 1.9 : 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppImageThumbnail(
                    url: imageUrl,
                    width: double.infinity,
                    height: double.infinity,
                    radius: eventFeed ? WayFloTokens.radiusCardValue : 0,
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
                            color: WayFloTokens.actionBlue,
                            borderRadius: WayFloTokens.radiusControl,
                          ),
                          child: Text(
                            badge!,
                            style: const TextStyle(
                              color: WayFloTokens.bgPrimary,
                              fontWeight: WayFloTypography.semibold,
                              fontSize: WayFloTypography.captionSize,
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
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: WayFloTokens.radiusControl,
                        ),
                        child: Column(
                          children: [
                            Text(
                              'TH${date!.toLocal().month}',
                              style: WayFloTypography.caption.copyWith(
                                color: WayFloTokens.destructive,
                                fontWeight: WayFloTypography.bold,
                              ),
                            ),
                            Text(
                              '${date!.toLocal().day}',
                              style: WayFloTypography.title2,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: eventFeed
                  ? const EdgeInsets.symmetric(
                      horizontal: WayFloTokens.space8,
                      vertical: WayFloTokens.space12,
                    )
                  : const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (eyebrow?.isNotEmpty == true)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        eyebrow!,
                        style: WayFloTypography.subheadline,
                      ),
                    ),
                  Text(
                    title,
                    style: eventFeed
                        ? WayFloTypography.title3.copyWith(
                            color: WfDashColors.text,
                          )
                        : WayFloTypography.headline,
                  ),
                  if (location?.isNotEmpty == true)
                    _line(Icons.location_on_outlined, location!),
                  if (schedule?.isNotEmpty == true)
                    _line(Icons.calendar_today_outlined, schedule!),
                ],
              ),
            ),
            if (eventFeed)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: WayFloTokens.space8),
                child: Divider(height: 1, color: WayFloTokens.borderSubtle),
              ),
          ],
        ),
      ),
    ),
  );
  Widget _line(IconData icon, String text) => Builder(
    builder: (context) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    ),
  );
}
