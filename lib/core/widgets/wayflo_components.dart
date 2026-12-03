import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:flutter/material.dart';
import 'wayflo_favorite_icon.dart';
import 'liquid_glass_surface.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';

enum WayFloStatusTone { neutral, info, success, warning, danger }

class WayFloStatusPalette {
  const WayFloStatusPalette({
    required this.foreground,
    required this.background,
  });

  final Color foreground;
  final Color background;
}

WayFloStatusPalette _statusPalette(
  BuildContext context,
  WayFloStatusTone tone,
) {
  final colors = Theme.of(context).colorScheme;
  return switch (tone) {
    WayFloStatusTone.info => WayFloStatusPalette(
      foreground: colors.primary,
      background: colors.primaryContainer,
    ),
    WayFloStatusTone.success => const WayFloStatusPalette(
      foreground: WayFloTokens.successText,
      background: WayFloTokens.successFill,
    ),
    WayFloStatusTone.warning => const WayFloStatusPalette(
      foreground: WayFloTokens.warningText,
      background: WayFloTokens.warningFill,
    ),
    WayFloStatusTone.danger => WayFloStatusPalette(
      foreground: colors.error,
      background: colors.errorContainer,
    ),
    WayFloStatusTone.neutral => WayFloStatusPalette(
      foreground: colors.onSurfaceVariant,
      background: colors.surfaceContainerHigh,
    ),
  };
}

enum WayFloButtonTone { primary, secondary, destructive }

class WayFloCard extends StatelessWidget {
  const WayFloCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(WayFloTokens.space16),
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final content = Padding(padding: padding, child: child);
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: SkyPress(
        enabled: onTap != null,
        child: Material(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: WayFloTokens.radiusCard,
            side: BorderSide(color: colors.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: onTap == null
              ? content
              : InkWell(onTap: onTap, child: content),
        ),
      ),
    );
  }
}

class WayFloSectionHeader extends StatelessWidget {
  const WayFloSectionHeader({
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final action = actionLabel != null && onAction != null
          ? TextButton(onPressed: onAction, child: Text(actionLabel!))
          : null;
      final heading = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: WayFloTypography.headline),
          if (subtitle != null) ...[
            const SizedBox(height: WayFloTokens.space4),
            Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      );
      final scaledBody = MediaQuery.textScalerOf(context).scale(17);
      final stacked = box.maxWidth < 340 || scaledBody > 22;
      if (stacked) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,
            if (action != null) ...[
              const SizedBox(height: WayFloTokens.space4),
              action,
            ],
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: heading),
          if (action != null) ...[
            const SizedBox(width: WayFloTokens.space12),
            action,
          ],
        ],
      );
    },
  );
}

class WayFloStatusBadge extends StatelessWidget {
  const WayFloStatusBadge({
    super.key,
    required this.label,
    this.tone = WayFloStatusTone.neutral,
    this.icon,
  });

  final String label;
  final WayFloStatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = _statusPalette(context, tone);
    return Semantics(
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: WayFloTokens.radiusControl,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: WayFloTokens.space8,
            vertical: WayFloTokens.space4,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: palette.foreground),
                const SizedBox(width: WayFloTokens.space4),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.foreground,
                    fontWeight: WayFloTypography.semibold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Neutral image placeholder that keeps its dimensions while media decodes.
class WayFloMediaPlaceholder extends StatelessWidget {
  const WayFloMediaPlaceholder({
    super.key,
    required this.height,
    this.borderRadius = WayFloTokens.radiusControl,
  });

  final double height;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: WayFloTokens.loadingFill,
        borderRadius: borderRadius,
      ),
    ),
  );
}

class WayFloMapControl extends StatelessWidget {
  const WayFloMapControl({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.loading = false,
    this.circular = false,
    this.glass = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;
  final bool circular;
  final bool glass;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final control = Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      value: loading ? 'Đang tải' : null,
      child: ExcludeSemantics(
        child: IconButton(
          tooltip: label,
          onPressed: loading ? null : onPressed,
          style: IconButton.styleFrom(
            minimumSize: const Size.square(WayFloTokens.mapControlSize),
            maximumSize: const Size.square(WayFloTokens.mapControlSize),
            foregroundColor: glass
                ? WayFloTokens.brandBlue
                : selected
                ? colors.onPrimary
                : colors.primary,
            backgroundColor: glass
                ? WayFloTokens.transparent
                : selected
                ? colors.primary
                : colors.surface,
            side: BorderSide(
              color: glass
                  ? WayFloTokens.transparent
                  : selected
                  ? colors.primary
                  : colors.outlineVariant,
            ),
            shape: circular
                ? const CircleBorder()
                : const RoundedRectangleBorder(
                    borderRadius: WayFloTokens.radiusControl,
                  ),
          ),
          icon: loading
              ? SizedBox.square(
                  dimension: 20,
                  child: WayFloActivityIndicator(
                    radius: 8,
                    color: selected ? colors.onPrimary : colors.primary,
                  ),
                )
              : Icon(icon, size: 23),
        ),
      ),
    );
    return glass
        ? LiquidGlassSurface(
            borderRadius: circular
                ? BorderRadius.circular(WayFloTokens.mapControlSize / 2)
                : WayFloTokens.radiusControl,
            blurSigma: 22,
            tint: selected ? WayFloTokens.selectedFill : null,
            child: control,
          )
        : control;
  }
}

class WayFloButton extends StatelessWidget {
  const WayFloButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tone = WayFloButtonTone.primary,
    this.loading = false,
    this.expand = true,
    this.compact = false,
    this.shape,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final WayFloButtonTone tone;
  final bool loading;
  final bool expand;
  final bool compact;
  final OutlinedBorder? shape;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final destructive = tone == WayFloButtonTone.destructive;
    final secondary = tone == WayFloButtonTone.secondary;
    final foreground = destructive
        ? WayFloTokens.destructive
        : secondary
        ? colors.primary
        : colors.onPrimary;
    final background = destructive
        ? colors.errorContainer
        : secondary
        ? colors.surface
        : colors.primary;

    final child = AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : WayFloTokens.motionFast,
      child: loading
          ? SizedBox.square(
              key: const ValueKey('loading'),
              dimension: 20,
              child: WayFloActivityIndicator(radius: 8, color: foreground),
            )
          : LayoutBuilder(
              key: const ValueKey('content'),
              builder: (context, bounds) {
                if (icon != null &&
                    bounds.maxWidth <
                        20 +
                            WayFloTokens.space8 +
                            MediaQuery.textScalerOf(
                              context,
                            ).scale(WayFloTypography.bodySize)) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 20),
                      const SizedBox(height: WayFloTokens.space4),
                      Text(label, textAlign: TextAlign.center),
                    ],
                  );
                }
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20),
                      const SizedBox(width: WayFloTokens.space8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: compact ? 1 : null,
                        overflow: compact ? TextOverflow.fade : null,
                        softWrap: !compact,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                );
              },
            ),
    );

    final button = FilledButton(
      onPressed: loading ? null : onPressed,
      style:
          FilledButton.styleFrom(
            minimumSize: const Size(
              WayFloTokens.minimumTouchTarget,
              WayFloTokens.controlHeight,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? WayFloTokens.space12 : WayFloTokens.space24,
              vertical: WayFloTokens.space12,
            ),
            foregroundColor: foreground,
            backgroundColor: background,
            disabledBackgroundColor: WayFloTokens.disabled,
            disabledForegroundColor: WayFloTokens.disabledLabel,
            side: secondary || destructive
                ? BorderSide(color: colors.outlineVariant)
                : BorderSide.none,
            shape:
                shape ??
                const RoundedRectangleBorder(
                  borderRadius: WayFloTokens.radiusButton,
                ),
            elevation: WayFloTokens.controlElevation,
            shadowColor: WayFloTokens.shadowFloating,
            textStyle: WayFloTypography.button,
          ).copyWith(
            // This component owns its tone; do not inherit the theme's blue paint.
            backgroundBuilder: (context, states, child) =>
                child ?? const SizedBox.shrink(),
          ),
      child: child,
    );
    final control = SkyPress(
      enabled: !loading && onPressed != null,
      child: button,
    );
    return expand ? SizedBox(width: double.infinity, child: control) : control;
  }
}

class WayFloIconButton extends StatelessWidget {
  const WayFloIconButton({
    super.key,
    this.icon,
    this.favoriteIcon,
    required this.label,
    required this.onPressed,
    this.filled = false,
  }) : assert(icon != null || favoriteIcon != null);

  final IconData? icon;
  final WayFloFavoriteIcon? favoriteIcon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) => SkyPress(
    enabled: onPressed != null,
    child: IconButton(
      tooltip: label,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(WayFloTokens.minimumTouchTarget),
        foregroundColor: Theme.of(context).colorScheme.primary,
        backgroundColor: filled
            ? Theme.of(context).colorScheme.primaryContainer
            : WayFloTokens.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: WayFloTokens.radiusControl,
        ),
      ),
      icon: favoriteIcon ?? Icon(icon, size: 22),
    ),
  );
}

class WayFloLargeTitle extends StatelessWidget {
  const WayFloLargeTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      WayFloTokens.pageInset,
      WayFloTokens.space16,
      WayFloTokens.pageInset,
      WayFloTokens.space12,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: WayFloTypography.title1),
              if (subtitle != null) ...[
                const SizedBox(height: WayFloTokens.space4),
                Text(subtitle!, style: Theme.of(context).textTheme.titleSmall),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: WayFloTokens.space12),
          trailing!,
        ],
      ],
    ),
  );
}

class WayFloGroupedSection extends StatelessWidget {
  const WayFloGroupedSection({
    super.key,
    required this.children,
    this.title,
    this.footer,
    this.trailing,
  });

  final String? title;
  final String? footer;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: WayFloTokens.pageInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null || trailing != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                WayFloTokens.space4,
                WayFloTokens.space8,
                WayFloTokens.space4,
                WayFloTokens.space8,
              ),
              child: Row(
                children: [
                  if (title != null)
                    Expanded(
                      child: Text(
                        title!.toUpperCase(),
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    )
                  else
                    const Spacer(),
                  trailing ?? const SizedBox.shrink(),
                ],
              ),
            ),
          Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: WayFloTokens.radiusCard,
              side: BorderSide(color: colors.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  children[i],
                  if (i != children.length - 1)
                    Divider(
                      height: 1,
                      indent: 56,
                      color: colors.outlineVariant,
                    ),
                ],
              ],
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                WayFloTokens.space4,
                WayFloTokens.space8,
                WayFloTokens.space4,
                0,
              ),
              child: Text(
                footer!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class WayFloListRow extends StatelessWidget {
  const WayFloListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
    this.destructive = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: WayFloTokens.space16,
              vertical: WayFloTokens.space12,
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 22,
                    color: destructive ? colors.error : colors.primary,
                  ),
                  const SizedBox(width: WayFloTokens.space16),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: destructive ? colors.error : null,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: WayFloTokens.space4),
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: WayFloTokens.space12),
                (trailing == null
                        ? null
                        : ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.sizeOf(context).width / 3,
                            ),
                            child: trailing,
                          )) ??
                    (onTap == null
                        ? const SizedBox.shrink()
                        : Icon(
                            Icons.chevron_right_rounded,
                            color: colors.onSurfaceVariant,
                          )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WayFloSearchField extends StatelessWidget {
  const WayFloSearchField({
    super.key,
    required this.hint,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.readOnly = false,
    this.trailing,
    this.floating = false,
    this.pill = false,
    this.focusNode,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final bool readOnly;
  final Widget? trailing;
  final bool floating;
  final bool pill;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: floating ? WayFloTokens.glassSurface : WayFloTokens.bgTint,
      borderRadius: pill
          ? const BorderRadius.all(Radius.circular(999))
          : WayFloTokens.radiusControl,
      boxShadow: WayFloTokens.shadowControl,
    ),
    child: TrimmedInput(
      child: TextField(
        focusNode: focusNode,
        controller: controller,
        readOnly: readOnly,
        onTap: onTap,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: pill
              ? WayFloTypography.body.copyWith(
                  color: WayFloTokens.textSecondary,
                )
              : null,
          prefixIcon: Icon(
            Icons.search_rounded,
            color: pill ? WayFloTokens.brandBlue : null,
          ),
          suffixIcon: trailing,
          constraints: const BoxConstraints(
            minHeight: WayFloTokens.searchHeight,
          ),
          filled: true,
          fillColor: floating ? WayFloTokens.glassSurface : WayFloTokens.bgTint,
          border: OutlineInputBorder(
            borderRadius: pill
                ? const BorderRadius.all(Radius.circular(999))
                : WayFloTokens.radiusControl,
            borderSide: BorderSide.none,
          ),
          focusedBorder: pill
              ? const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                  borderSide: BorderSide(color: WayFloTokens.brandBlue),
                )
              : null,
          enabledBorder: OutlineInputBorder(
            borderRadius: pill
                ? const BorderRadius.all(Radius.circular(999))
                : WayFloTokens.radiusControl,
            borderSide: BorderSide.none,
          ),
        ),
      ),
    ),
  );
}

/// Shared 44pt dropdown used by Events, Reviews and future filter bars.
class WayFloFilterDropdown<T> extends StatelessWidget {
  const WayFloFilterDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.semanticLabel,
    this.leading,
    this.filtered,
  });

  final T value;
  final Map<T, String> items;
  final ValueChanged<T?>? onChanged;
  final String? semanticLabel;
  final IconData? leading;
  final bool? filtered;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    button: true,
    child: AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : WayFloTokens.motionStandard,
      decoration: BoxDecoration(
        color: filtered == true
            ? WayFloTokens.selectedFill
            : WayFloTokens.bgTint,
        borderRadius: WayFloTokens.radiusControl,
        boxShadow: onChanged == null ? null : WayFloTokens.shadowControl,
      ),
      child: DropdownButtonFormField<T>(
        key: ValueKey(value),
        menuMaxHeight: 300,
        initialValue: value,
        isExpanded: true,
        onChanged: onChanged,
        icon: filtered == null
            ? const Icon(Icons.keyboard_arrow_down_rounded, size: 20)
            : WayFloFilterIndicator(
                selected: filtered!,
                icon: Icons.keyboard_arrow_down_rounded,
              ),
        decoration: InputDecoration(
          isDense: true,
          prefixIcon: leading == null ? null : Icon(leading, size: 20),
          filled: true,
          fillColor: WayFloTokens.transparent,
          constraints: const BoxConstraints(
            minHeight: WayFloTokens.minimumTouchTarget,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: WayFloTokens.space12,
          ),
          border: const OutlineInputBorder(
            borderRadius: WayFloTokens.radiusControl,
            borderSide: BorderSide.none,
          ),
          enabledBorder: const OutlineInputBorder(
            borderRadius: WayFloTokens.radiusControl,
            borderSide: BorderSide.none,
          ),
        ),
        items: items.entries
            .map(
              (entry) => DropdownMenuItem<T>(
                value: entry.key,
                child: Text(
                  entry.value,
                  style: WayFloTypography.body,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(growable: false),
      ),
    ),
  );
}

enum WayFloStateTone { empty, loading, error }

class WayFloStateView extends StatelessWidget {
  const WayFloStateView({
    super.key,
    required this.tone,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final WayFloStateTone tone;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final loading = tone == WayFloStateTone.loading;
    final error = tone == WayFloStateTone.error;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      label: '$title. $message',
      child: Padding(
        padding: const EdgeInsets.all(WayFloTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              const SizedBox.square(
                dimension: 28,
                child: WayFloActivityIndicator(radius: 8),
              )
            else
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: error
                      ? colors.errorContainer
                      : colors.primaryContainer,
                  borderRadius: WayFloTokens.radiusCard,
                ),
                alignment: Alignment.center,
                child: Icon(
                  error ? Icons.wifi_off_rounded : Icons.explore_outlined,
                  color: error ? colors.error : colors.primary,
                  size: 28,
                ),
              ),
            const SizedBox(height: WayFloTokens.space16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: WayFloTokens.space8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: WayFloTokens.space24),
              WayFloButton(
                label: actionLabel!,
                onPressed: onAction,
                expand: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class WayFloFilterIndicator extends StatelessWidget {
  const WayFloFilterIndicator({
    super.key,
    required this.selected,
    required this.icon,
    this.color = WayFloTokens.brandBlue,
  });

  final bool selected;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : WayFloTokens.motionFast,
      child: Icon(
        selected ? Icons.check_rounded : icon,
        key: ValueKey(selected),
        size: 18,
        color: color,
      ),
    ),
  );
}

class WayFloFilterChip extends StatelessWidget {
  const WayFloFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: WayFloTokens.minimumTouchTarget,
      child: FilterChip(
        selected: selected,
        onSelected: onSelected,
        showCheckmark: true,
        checkmarkColor: colors.onPrimary,
        chipAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? ChipAnimationStyle(
                selectAnimation: AnimationStyle.noAnimation,
                avatarDrawerAnimation: AnimationStyle.noAnimation,
              )
            : null,
        avatar: icon != null
            ? Icon(
                icon,
                size: 16,
                color: selected ? colors.onPrimary : colors.primary,
              )
            : null,
        label: Text(label),
        labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: selected ? colors.onPrimary : colors.onSurface,
          fontWeight: selected
              ? WayFloTypography.semibold
              : WayFloTypography.medium,
        ),
        backgroundColor: colors.surface,
        selectedColor: colors.primary,
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: WayFloTokens.radiusControl,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: WayFloTokens.space12,
          vertical: WayFloTokens.space8,
        ),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class WayFloTextField extends StatelessWidget {
  const WayFloTextField({
    super.key,
    this.controller,
    this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.maxLines = 1,
    this.readOnly = false,
    this.autofocus = false,
    this.focusNode,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;
  final int? maxLines;
  final bool readOnly;
  final bool autofocus;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: WayFloTypography.semibold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: WayFloTokens.space8),
        ],
        TrimmedInput(
          child: TextFormField(
            controller: controller,
            focusNode: focusNode,
            autofocus: autofocus,
            readOnly: readOnly,
            obscureText: obscureText,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            maxLines: maxLines,
            onChanged: onChanged,
            onFieldSubmitted: onSubmitted,
            validator: validator,
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: hintText,
              helperText: helperText,
              errorText: errorText,
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, size: 20)
                  : null,
              suffixIcon: suffixIcon,
              filled: true,
              fillColor: colors.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: WayFloTokens.space16,
                vertical: WayFloTokens.space12,
              ),
              constraints: const BoxConstraints(
                minHeight: WayFloTokens.controlHeight,
              ),
              border: OutlineInputBorder(
                borderRadius: WayFloTokens.radiusControl,
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: WayFloTokens.radiusControl,
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: WayFloTokens.radiusControl,
                borderSide: BorderSide(color: colors.primary, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: WayFloTokens.radiusControl,
                borderSide: BorderSide(color: colors.error),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class WayFloAppBar extends StatelessWidget implements PreferredSizeWidget {
  const WayFloAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.leading,
    this.actions,
    this.showBack = true,
    this.centerTitle = true,
    this.onBack,
    this.backgroundColor,
    this.bottom,
    this.showBottomDivider = false,
  });

  final String? title;
  final Widget? titleWidget;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showBack;
  final bool centerTitle;
  final VoidCallback? onBack;
  final Color? backgroundColor;
  final PreferredSizeWidget? bottom;
  final bool showBottomDivider;

  double get _toolbarHeight =>
      (leading == null && showBack) || leading is AppBackButton
      ? AppBackButton.targetSize + WayFloTokens.space8
      : WayFloTokens.controlHeight;

  @override
  Size get preferredSize =>
      Size.fromHeight(_toolbarHeight + (bottom?.preferredSize.height ?? 0.0));

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final canPop = Navigator.canPop(context);
    final effectiveLeading =
        leading ??
        (showBack && canPop
            ? AppBackButton(
                tooltip: 'Quay lại',
                onPressed: onBack ?? () => Navigator.maybePop(context),
              )
            : null);

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: centerTitle,
      toolbarHeight: _toolbarHeight,
      backgroundColor: backgroundColor,
      leading: effectiveLeading,
      leadingWidth: effectiveLeading is AppBackButton
          ? AppBackButton.targetSize + 2 * WayFloTokens.pageInset
          : null,
      title:
          titleWidget ??
          (title != null
              ? Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis)
              : null),
      actions: actions,
      bottom:
          bottom ??
          (showBottomDivider
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: colors.outlineVariant,
                  ),
                )
              : null),
    );
  }
}

class WayFloSegmentedControl<T> extends StatelessWidget {
  const WayFloSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelectionChanged,
    this.segmentKeys = const {},
    this.segmentFlex = const {},
    this.scrollable = false,
  });

  final bool scrollable;
  final Map<T, String> segments;
  final Map<T, Key> segmentKeys;
  final Map<T, int> segmentFlex;
  final T selected;
  final ValueChanged<T> onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final control = Container(
      constraints: const BoxConstraints(
        minHeight: WayFloTokens.minimumTouchTarget,
      ),
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: WayFloTokens.bgTint,
        borderRadius: WayFloTokens.radiusControl,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: segments.entries.map((entry) {
          final isSelected = entry.key == selected;
          final segment = Semantics(
            selected: isSelected,
            button: true,
            inMutuallyExclusiveGroup: true,
            child: GestureDetector(
              key: segmentKeys[entry.key],
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelectionChanged(entry.key),
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : WayFloTokens.motionFast,
                curve: WayFloTokens.motionCurve,
                constraints: const BoxConstraints(
                  minHeight: WayFloTokens.controlHeight - 4,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? colors.surface : WayFloTokens.transparent,
                  borderRadius: BorderRadius.circular(
                    WayFloTokens.radiusControlValue - 2,
                  ),
                  boxShadow: isSelected ? WayFloTokens.shadowControl : null,
                ),
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(
                  horizontal: scrollable ? 16 : 4,
                  vertical: 8,
                ),
                child: Text(
                  entry.value,
                  textAlign: TextAlign.center,
                  style: WayFloTypography.body.copyWith(
                    fontWeight: isSelected
                        ? WayFloTypography.semibold
                        : WayFloTypography.medium,
                    color: isSelected
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
          return scrollable
              ? segment
              : Expanded(flex: segmentFlex[entry.key] ?? 1, child: segment);
        }).toList(),
      ),
    );
    return scrollable
        ? SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: control,
          )
        : control;
  }
}

AnimationStyle wayFloSheetAnimationStyle(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? AnimationStyle.noAnimation
    : const AnimationStyle(
        duration: WayFloTokens.motionStandard,
        reverseDuration: WayFloTokens.motionStandard,
      );

Future<T?> showWayFloSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) => showWayFloGlassSheet<T>(
  context: context,
  isScrollControlled: isScrollControlled,
  sheetAnimationStyle: wayFloSheetAnimationStyle(context),
  showDragHandle: true,
  useSafeArea: true,
  builder: builder,
);

Future<bool> showWayFloConfirmation({
  required BuildContext context,
  required String title,
  required String message,
  String cancelLabel = 'Hủy',
  String confirmLabel = 'Xác nhận',
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierColor: WayFloTokens.scrim,
      builder: (dialogContext) => WayFloGlassDialog(
        destructiveAction: destructive,
        icon: destructive
            ? Icons.warning_amber_rounded
            : Icons.info_outline_rounded,
        tone: destructive ? WayFloOverlayTone.danger : WayFloOverlayTone.info,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: destructive
                ? TextButton.styleFrom(
                    foregroundColor: Theme.of(dialogContext).colorScheme.error,
                  )
                : null,
            child: Text(confirmLabel),
          ),
        ],
      ),
    ) ??
    false;
