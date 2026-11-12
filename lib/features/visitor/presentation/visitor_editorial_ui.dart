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
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Expanded(child: Text(title, style: WayFloTypography.title1)),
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
    this.raised = false,
  });
  final String title;
  final VoidCallback onTap;
  final String? imageUrl, eyebrow, location, schedule, badge;
  final DateTime? date;
  final bool eventFeed;
  final bool raised;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: WayFloTokens.radiusCard,
        boxShadow: raised || eventFeed ? WfDashShadows.card : const [],
      ),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: WayFloTokens.radiusCard,
          side: BorderSide(
            color: eventFeed
                ? WayFloTokens.borderSubtle
                : Theme.of(context).colorScheme.outlineVariant,
          ),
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
                              color: WayFloTokens.actionBlue,
                              borderRadius: WayFloTokens.radiusControl,
                            ),
                            child: Text(
                              badge!,
                              style: WayFloTypography.caption.copyWith(
                                color: WayFloTokens.bgPrimary,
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
                padding: eventFeed || raised
                    ? const EdgeInsets.symmetric(
                        horizontal: WayFloTokens.space16,
                        vertical: WayFloTokens.space16,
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
            ],
          ),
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
