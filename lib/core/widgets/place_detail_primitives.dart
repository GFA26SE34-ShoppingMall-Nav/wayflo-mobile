import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';

/// Matches the media cards in the POI promotion and event sections.
class PoiMediaShelfSkeleton extends StatelessWidget {
  const PoiMediaShelfSkeleton({super.key});

  static const cardWidth = 172.0;
  static const cardHeight = 168.0;
  static const gap = 12.0;
  static const radius = BorderRadius.all(Radius.circular(18));

  @override
  Widget build(BuildContext context) => SizedBox(
    height: cardHeight,
    child: ListView.separated(
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      scrollDirection: Axis.horizontal,
      itemCount: 2,
      separatorBuilder: (_, _) => const SizedBox(width: gap),
      itemBuilder: (_, _) => const WayFloSkeleton(
        width: cardWidth,
        height: cardHeight,
        borderRadius: radius,
      ),
    ),
  );
}

class PlaceDetailEmptySection extends StatelessWidget {
  const PlaceDetailEmptySection({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title, message;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 28, color: WayFloTokens.brandBlue),
      const SizedBox(width: WayFloTokens.space20),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: WayFloTypography.headline),
            const SizedBox(height: WayFloTokens.space4),
            Text(message, style: WayFloTypography.subheadline),
          ],
        ),
      ),
    ],
  );
}

/// Shared visual structure for building and POI detail screens.
class PlaceDetailSectionHeader extends StatelessWidget {
  const PlaceDetailSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: WayFloTokens.ink,
                fontWeight: WayFloTypography.extraBold,
              ),
            ),
            if (subtitle?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
      if (actionLabel != null && onAction != null)
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(actionLabel!),
        ),
    ],
  );
}

class PlaceDetailInformationRow extends StatelessWidget {
  const PlaceDetailInformationRow({
    super.key,
    required this.icon,
    required this.text,
    this.iconColor,
  });

  final IconData icon;
  final String text;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        icon,
        size: 20,
        color: iconColor ?? Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      const SizedBox(width: WayFloTokens.space12),
      Expanded(
        child: Text(
          text,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: WayFloTokens.ink),
        ),
      ),
    ],
  );
}

class PlaceDetailExpandableIntro extends StatelessWidget {
  const PlaceDetailExpandableIntro({
    super.key,
    required this.description,
    required this.expanded,
    required this.onToggle,
    this.helper,
    this.actionBelow = false,
  });

  final String description;
  final bool expanded;
  final VoidCallback onToggle;
  final String? helper;
  final bool actionBelow;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final style = Theme.of(
        context,
      ).textTheme.bodyLarge!.copyWith(color: WayFloTokens.ink);
      final painter = TextPainter(
        text: TextSpan(text: description, style: style),
        maxLines: 2,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: bounds.maxWidth);
      final canExpand = painter.didExceedMaxLines;
      painter.dispose();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PlaceDetailSectionHeader(
            title: 'Giới thiệu',
            actionLabel: canExpand && !actionBelow
                ? (expanded ? 'Thu gọn' : 'Xem thêm')
                : null,
            onAction: canExpand ? onToggle : null,
          ),
          const SizedBox(height: 4),
          Text(
            description,
            maxLines: expanded ? null : 2,
            overflow: expanded ? null : TextOverflow.ellipsis,
            style: style,
          ),
          if (canExpand && actionBelow)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onToggle,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  foregroundColor: WayFloTokens.brandBlue,
                ),
                child: Text(expanded ? 'Thu gọn' : 'Xem thêm'),
              ),
            ),
          if (helper != null) ...[
            const SizedBox(height: 3),
            Text(helper!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      );
    },
  );
}

class PlaceDetailContactAction extends StatelessWidget {
  const PlaceDetailContactAction({
    super.key,
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    return Semantics(
      button: enabled,
      enabled: enabled,
      label: value == null ? '$label chưa cập nhật' : '$label $value',
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 4 : WayFloTokens.space12,
              vertical: WayFloTokens.space8,
            ),
            child: Row(
              children: [
                Container(
                  width: compact ? 32 : 36,
                  height: compact ? 32 : 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: enabled
                        ? colors.primaryContainer
                        : colors.surfaceContainerHigh,
                    borderRadius: WayFloTokens.radiusControl,
                  ),
                  child: Icon(
                    icon,
                    size: 19,
                    color: enabled ? colors.primary : colors.onSurfaceVariant,
                  ),
                ),
                SizedBox(width: compact ? 7 : WayFloTokens.space12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: WayFloTypography.semibold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        value ?? 'Chưa cập nhật',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (enabled && !compact)
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.onSurfaceVariant,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PlaceDetailContactSection extends StatelessWidget {
  const PlaceDetailContactSection({
    super.key,
    required this.actions,
    this.horizontal = false,
  });

  final List<Widget> actions;
  final bool horizontal;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const PlaceDetailSectionHeader(title: 'Thông tin liên hệ'),
      const SizedBox(height: WayFloTokens.space8),
      if (horizontal && MediaQuery.textScalerOf(context).scale(14) <= 18)
        Row(
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0)
                const SizedBox(height: 38, child: VerticalDivider(width: 12)),
              Expanded(child: actions[i]),
            ],
          ],
        )
      else
        Material(
          color: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: WayFloTokens.radiusCard,
            side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                actions[i],
                if (i != actions.length - 1)
                  Divider(
                    height: 1,
                    indent: 60,
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
              ],
            ],
          ),
        ),
    ],
  );
}
