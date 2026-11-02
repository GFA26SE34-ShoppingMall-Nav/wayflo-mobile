import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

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
            Text(title, style: WfDashType.cardTitle),
            if (subtitle?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: const TextStyle(
                  color: WfDashColors.textSecondary,
                  fontSize: 13,
                ),
              ),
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
    this.iconColor = WfDashColors.textSecondary,
  });

  final IconData icon;
  final String text;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: iconColor),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
            color: WfDashColors.textSecondary,
            fontSize: 15,
            height: 1.4,
          ),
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
  });

  final String description;
  final bool expanded;
  final VoidCallback onToggle;
  final String? helper;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      const style = TextStyle(
        color: WfDashColors.textSecondary,
        fontSize: 15,
        height: 1.4,
      );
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
            actionLabel: canExpand ? (expanded ? 'Thu gọn' : 'Xem thêm') : null,
            onAction: canExpand ? onToggle : null,
          ),
          const SizedBox(height: 4),
          Text(
            description,
            maxLines: expanded ? null : 2,
            overflow: expanded ? null : TextOverflow.ellipsis,
            style: style,
          ),
          if (helper != null) ...[
            const SizedBox(height: 3),
            Text(
              helper!,
              style: const TextStyle(
                color: WfDashColors.textSecondary,
                fontSize: 12,
              ),
            ),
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
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    enabled: onTap != null,
    label: value == null ? '$label chưa cập nhật' : '$label $value',
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFFEAF3FF),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: onTap == null
                      ? WfDashColors.textSecondary
                      : WfDashColors.primary,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      value ?? 'Chưa cập nhật',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: WfDashColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class PlaceDetailContactSection extends StatelessWidget {
  const PlaceDetailContactSection({super.key, required this.actions});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const PlaceDetailSectionHeader(title: 'Thông tin liên hệ'),
      const SizedBox(height: 6),
      LayoutBuilder(
        builder: (context, bounds) {
          final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
          if (bounds.maxWidth < 330 || largeText) {
            return Column(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  actions[i],
                  if (i != actions.length - 1)
                    const Divider(height: 1, indent: 51),
                ],
              ],
            );
          }
          return Row(
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                Expanded(child: actions[i]),
                if (i != actions.length - 1)
                  Container(
                    width: 1,
                    height: 38,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    color: WfDashColors.cardBorder,
                  ),
              ],
            ],
          );
        },
      ),
    ],
  );
}
