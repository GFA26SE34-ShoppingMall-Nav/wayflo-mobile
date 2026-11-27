import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'wayflo_favorite_icon.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';

/// Visual implementation of the four approved reference screens, independent
/// of the previous widget layouts. Controllers and API callbacks stay outside.
abstract final class ReferenceStyle {
  static const blue = WfDashColors.primary;
  static const ink = WfDashColors.text;
  static const muted = WfDashColors.textSecondary;
  static const line = WfDashColors.cardBorder;
  static const soft = WfDashColors.tint100;
  static const shadow = WfDashShadows.card;
}

class ReferenceSurface extends StatelessWidget {
  const ReferenceSurface({
    super.key,
    required this.child,
    this.onTap,
    this.color = WayFloTokens.bgPrimary,
    this.radius = WfDashRadius.base,
    this.featured = false,
    this.controlShadow = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  final bool featured;
  final bool controlShadow;
  @override
  Widget build(BuildContext context) => SkyPress(
    enabled: onTap != null,
    child: Container(
      decoration: dashScopedSurface(
        context,
        radius: WfDashRadius.base,
        color: featured || color == WayFloTokens.bgPrimary ? null : color,
        featured: featured,
      ).copyWith(boxShadow: controlShadow ? WayFloTokens.shadowControl : null),
      child: Material(
        color: WayFloTokens.transparent,
        borderRadius: BorderRadius.circular(
          DashVisitorScope.radius(context, radius),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: child),
      ),
    ),
  );
}

class ReferenceIconButton extends StatelessWidget {
  const ReferenceIconButton({
    super.key,
    this.icon,
    this.favoriteIcon,
    required this.label,
    this.onPressed,
    this.loading = false,
  }) : assert(icon != null || favoriteIcon != null);
  final IconData? icon;
  final WayFloFavoriteIcon? favoriteIcon;
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: WayFloTokens.minimumTouchTarget,
    child: IconButton.outlined(
      tooltip: label,
      onPressed: loading ? null : onPressed,
      style: IconButton.styleFrom(
        foregroundColor: ReferenceStyle.blue,
        backgroundColor: WayFloTokens.bgPrimary,
        side: const BorderSide(color: ReferenceStyle.line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WfDashRadius.base),
        ),
      ),
      icon: loading
          ? const SizedBox.square(
              dimension: 18,
              child: WayFloActivityIndicator(radius: 8),
            )
          : favoriteIcon ?? Icon(icon, size: 22),
    ),
  );
}

class ReferenceSearchField extends StatelessWidget {
  const ReferenceSearchField({
    super.key,
    this.controller,
    required this.hint,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onMic,
    this.onQr,
  });
  final TextEditingController? controller;
  final String hint;
  final bool readOnly;
  final VoidCallback? onTap, onClear, onMic, onQr;
  final ValueChanged<String>? onChanged, onSubmitted;
  @override
  Widget build(BuildContext context) => ReferenceSurface(
    controlShadow: true,
    radius: 14,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 50),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 14, right: 10),
            child: Icon(
              Icons.search_rounded,
              size: 23,
              color: ReferenceStyle.blue,
            ),
          ),
          Expanded(
            child: TrimmedInput(
              child: TextField(
                controller: controller,
                readOnly: readOnly,
                onTap: onTap,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                textInputAction: TextInputAction.search,
                style: WayFloTypography.body.copyWith(
                  color: ReferenceStyle.ink,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: WayFloTypography.body.copyWith(
                    color: ReferenceStyle.muted,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          if (onClear != null)
            IconButton(
              tooltip: 'Xóa tìm kiếm',
              onPressed: onClear,
              icon: const Icon(
                Icons.close_rounded,
                size: 19,
                color: ReferenceStyle.muted,
              ),
            ),
          ...[
            if (onMic != null)
              IconButton(
                tooltip: 'Tìm kiếm bằng giọng nói',
                onPressed: onMic,
                icon: const Icon(
                  Icons.mic_none_rounded,
                  size: 21,
                  color: ReferenceStyle.blue,
                ),
              ),
            if (onQr != null) ...[
              Container(width: 1, height: 20, color: ReferenceStyle.line),
              IconButton(
                tooltip: 'Quét mã QR',
                onPressed: onQr,
                icon: const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 21,
                  color: ReferenceStyle.blue,
                ),
              ),
            ],
          ],
          const SizedBox(width: 4),
        ],
      ),
    ),
  );
}

class ReferenceChip extends StatelessWidget {
  const ReferenceChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.selected = false,
    this.solid = false,
  });
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool selected, solid;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Material(
      color: selected && solid ? ReferenceStyle.blue : WayFloTokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(WfDashRadius.base),
        side: BorderSide(
          color: selected ? WfDashColors.tint300 : ReferenceStyle.line,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18,
                  color: selected && solid
                      ? WayFloTokens.bgPrimary
                      : ReferenceStyle.blue,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: WayFloTypography.caption.copyWith(
                  color: selected && solid
                      ? WayFloTokens.bgPrimary
                      : selected
                      ? ReferenceStyle.blue
                      : ReferenceStyle.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class ReferenceMedia extends StatelessWidget {
  const ReferenceMedia({
    super.key,
    this.isLogo = false,
    this.url,
    this.icon = Icons.storefront_outlined,
    this.width = 100,
    this.height = 110,
  });
  final bool isLogo;
  final String? url;
  final IconData icon;
  final double width, height;
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url ?? '');
    final fallback = Container(
      color: WayFloTokens.bgTint,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: WfDashColors.tint300,
            size: 32,
            applyTextScaling: false,
          ),
          const SizedBox(height: 6),
          Text(
            'Chưa có ảnh',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: WayFloTypography.caption.copyWith(
              color: ReferenceStyle.muted,
            ),
          ),
        ],
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(WfDashRadius.base),
      child: SizedBox(
        width: width,
        height: height,
        child:
            uri != null &&
                ['http', 'https'].contains(uri.scheme) &&
                uri.host.isNotEmpty
            ? WayFloNetworkImage(
                uri.toString(),
                isLogo: isLogo,
                fit: BoxFit.cover,
                cacheWidth: 360,
                errorBuilder: (_, error, stack) => fallback,
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : fallback,
              )
            : fallback,
      ),
    );
  }
}

class ReferenceDestinationCard extends StatelessWidget {
  const ReferenceDestinationCard({
    super.key,
    this.isLogo = false,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.imageUrl,
    this.reason,
    this.open,
    this.action,
    this.compact = false,
  });
  final bool isLogo;
  final String title, subtitle;
  final String? imageUrl, reason, action;
  final bool? open;
  final bool compact;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: ReferenceSurface(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(compact ? 10 : 0),
        child: Row(
          children: [
            ReferenceMedia(
              url: imageUrl,
              isLogo: isLogo,
              width: compact ? 60 : 112,
              height: compact
                  ? 70
                  : reason != null || open != null
                  ? 136
                  : 110,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: compact ? 0 : 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: WayFloTypography.button.copyWith(
                        color: ReferenceStyle.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: WayFloTypography.caption.copyWith(
                        color: ReferenceStyle.muted,
                      ),
                    ),
                    if (open != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: open!
                              ? WfDashColors.successBackground
                              : ReferenceStyle.soft,
                          borderRadius: BorderRadius.circular(
                            WfDashRadius.base,
                          ),
                        ),
                        child: Text(
                          open! ? '●  Đang mở' : 'Đang đóng',
                          style: WayFloTypography.caption.copyWith(
                            color: open!
                                ? WfDashColors.success
                                : ReferenceStyle.muted,
                          ),
                        ),
                      ),
                    ],
                    if (reason != null) ...[
                      const SizedBox(height: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: ReferenceStyle.soft,
                          borderRadius: BorderRadius.circular(
                            WfDashRadius.base,
                          ),
                        ),
                        child: Text(
                          reason!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: WayFloTypography.caption.copyWith(
                            color: ReferenceStyle.blue,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (action == null)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: ReferenceStyle.blue,
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: OutlinedButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.near_me_outlined, size: 16),
                  label: Text(action!, style: WayFloTypography.button),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(44, 44),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class ReferencePage extends StatelessWidget {
  const ReferencePage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.action,
  });
  final String title, subtitle;
  final Widget child;
  final Widget? action;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: WayFloTokens.bgPrimary,
    child: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: WayFloTypography.title1.copyWith(
                          color: ReferenceStyle.ink,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        subtitle,
                        style: WayFloTypography.body.copyWith(
                          color: ReferenceStyle.muted,
                        ),
                      ),
                    ],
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

class ReferenceSection extends StatelessWidget {
  const ReferenceSection(this.title, {super.key, this.action});
  final String title;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: WayFloTypography.headline.copyWith(
              color: ReferenceStyle.ink,
            ),
          ),
        ),
        ?action,
      ],
    ),
  );
}

class ReferenceBuildingCard extends StatelessWidget {
  const ReferenceBuildingCard({
    super.key,
    required this.name,
    required this.address,
    this.imageUrl,
    required this.on3d,
    this.onDirections,
    this.onSaved,
    this.saved = false,
    this.routing = false,
  });
  final String name, address;
  final String? imageUrl;
  final VoidCallback on3d;
  final VoidCallback? onDirections, onSaved;
  final bool saved, routing;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final small =
          box.maxWidth < 330 || MediaQuery.textScalerOf(context).scale(12) > 15;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ReferenceMedia(
            url: imageUrl,
            icon: Icons.apartment_outlined,
            width: small ? 60 : 88,
            height: 118,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: WayFloTypography.headline.copyWith(
                    color: ReferenceStyle.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: ReferenceStyle.muted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WayFloTypography.caption.copyWith(
                          color: ReferenceStyle.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: on3d,
                        style: FilledButton.styleFrom(
                          backgroundColor: ReferenceStyle.blue,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(44, 44),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Flexible(
                              child: Text(
                                'Xem bản đồ 3D',
                                textAlign: TextAlign.center,
                                style: WayFloTypography.button,
                              ),
                            ),
                            if (!small) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.arrow_forward_rounded, size: 16),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ReferenceIconButton(
                      icon: Icons.near_me_outlined,
                      label: 'Chỉ đường',
                      onPressed: onDirections,
                      loading: routing,
                    ),
                    const SizedBox(width: 8),
                    ReferenceIconButton(
                      favoriteIcon: WayFloFavoriteIcon(saved: saved, size: 22),
                      label: saved ? 'Bỏ lưu tòa nhà' : 'Lưu tòa nhà',
                      onPressed: onSaved,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
