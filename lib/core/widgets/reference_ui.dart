import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_design_tokens.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';

/// Visual implementation of the four approved reference screens, independent
/// of the previous widget layouts. Controllers and API callbacks stay outside.
abstract final class ReferenceStyle {
  static const blue = WfColors.actionPrimary;
  static const ink = WfColors.textHeading;
  static const muted = WfColors.textSecondary;
  static const line = WfColors.borderDefault;
  static const soft = WfColors.backgroundSubtle;
  static const shadow = SkyVisuals.cardShadow;
}

class ReferenceSurface extends StatelessWidget {
  const ReferenceSurface({
    super.key,
    required this.child,
    this.onTap,
    this.color = Colors.white,
    this.radius = WfRadius.card,
    this.featured = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  final bool featured;
  @override
  Widget build(BuildContext context) => SkyPress(
    enabled: onTap != null,
    child: Container(
      decoration: SkyVisuals.surface(
        radius: radius,
        color: featured || color == Colors.white ? null : color,
        featured: featured,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: child),
      ),
    ),
  );
}

class ReferenceIconButton extends StatelessWidget {
  const ReferenceIconButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.loading = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: WfSize.touchTarget,
    child: IconButton.outlined(
      tooltip: label,
      onPressed: loading ? null : onPressed,
      style: IconButton.styleFrom(
        foregroundColor: ReferenceStyle.blue,
        backgroundColor: Colors.white,
        side: const BorderSide(color: ReferenceStyle.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: loading
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon, size: 22),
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
            child: TextField(
              controller: controller,
              readOnly: readOnly,
              onTap: onTap,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              textInputAction: TextInputAction.search,
              style: const TextStyle(
                fontSize: 14,
                height: 1.35,
                color: ReferenceStyle.ink,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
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
      color: selected && solid ? ReferenceStyle.blue : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: BorderSide(
          color: selected ? const Color(0xFFC7D9FF) : ReferenceStyle.line,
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
                  color: selected && solid ? Colors.white : ReferenceStyle.blue,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge!.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected && solid
                      ? Colors.white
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
    this.url,
    this.icon = Icons.storefront_outlined,
    this.width = 100,
    this.height = 110,
  });
  final String? url;
  final IconData icon;
  final double width, height;
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url ?? '');
    final fallback = Container(
      color: const Color(0xFFEAF3FF),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: const Color(0xFF8CB5F4),
            size: 32,
            applyTextScaling: false,
          ),
          const SizedBox(height: 6),
          const Text(
            'Chưa có ảnh',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9, color: ReferenceStyle.muted),
          ),
        ],
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: width,
        height: height,
        child:
            uri != null &&
                ['http', 'https'].contains(uri.scheme) &&
                uri.host.isNotEmpty
            ? Image.network(
                uri.toString(),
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
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.imageUrl,
    this.reason,
    this.open,
    this.action,
    this.compact = false,
  });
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
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: ReferenceStyle.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.4,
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
                              ? const Color(0xFFE2F8EF)
                              : ReferenceStyle.soft,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          open! ? '●  Đang mở' : 'Đang đóng',
                          style: TextStyle(
                            fontSize: 11,
                            color: open!
                                ? const Color(0xFF059669)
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
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          reason!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            height: 1.3,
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
                  label: Text(action!, style: const TextStyle(fontSize: 11)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 40),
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
    color: Colors.white,
    child: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 26,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          color: ReferenceStyle.ink,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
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
            style: const TextStyle(
              fontSize: 20,
              height: 1.2,
              fontWeight: FontWeight.w700,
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
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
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
                        style: const TextStyle(
                          fontSize: 11,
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
                          minimumSize: const Size(0, 44),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Flexible(
                              child: Text(
                                'Xem bản đồ 3D',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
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
                      icon: saved
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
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
