import 'dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';
export 'package:wayflo_mobile/app/theme/wayflo_design_tokens.dart';

/// Scoped to entry/auth/setup. Existing visitor and staff themes stay unchanged.
abstract final class SkyGlass {
  static ThemeData theme(BuildContext context) =>
      DashVisitorTheme.themeData(Theme.of(context));

  static InputDecoration input({
    required String hint,
    IconData? icon,
    Widget? suffix,
    String? error,
  }) => InputDecoration(
    hintText: hint,
    errorText: error,
    prefixIcon: icon == null
        ? null
        : Icon(icon, color: WfDashColors.textSecondary, size: 22),
    suffixIcon: suffix,
  );

  static Widget label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: WfDashType.button),
  );

  static Widget divider() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 20),
    child: Row(
      children: [
        Expanded(child: Divider(color: WfDashColors.cardBorder)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text('Hoặc', style: WfDashType.caption),
        ),
        Expanded(child: Divider(color: WfDashColors.cardBorder)),
      ],
    ),
  );
}

/// Scrollable content with optional persistent setup actions above the safe area.
class SkyPage extends StatelessWidget {
  const SkyPage({
    super.key,
    required this.child,
    this.footer,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final Widget? footer;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Theme(
    data: SkyGlass.theme(context),
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: WayFloTokens.transparent,
        systemNavigationBarColor: WfDashColors.background,
      ),
      child: Scaffold(
        backgroundColor: WfDashColors.background,
        body: SkyBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Padding(padding: padding, child: child),
                      ),
                    ),
                  ),
                ),
                if (footer != null)
                  Container(
                    width: double.infinity,
                    color: WfDashColors.background,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                          child: footer!,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class SkyWordmark extends StatelessWidget {
  const SkyWordmark({super.key, this.size = 30});
  final double size;
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: const [
        TextSpan(
          text: 'Way',
          style: TextStyle(color: WfDashColors.text),
        ),
        TextSpan(
          text: 'Flo',
          style: TextStyle(color: WfDashColors.primary),
        ),
      ],
    ),
    // Brand artwork has a fixed size, like a logo image. Content still scales.
    textScaler: TextScaler.noScaling,
    style: TextStyle(
      fontSize: size,
      fontWeight: WayFloTypography.extraBold,
      letterSpacing: -1.2,
    ),
  );
}

class SkyBack extends StatelessWidget {
  const SkyBack({super.key});
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: IconButton(
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: () => Navigator.of(context).maybePop(),
      style: IconButton.styleFrom(
        backgroundColor: WayFloTokens.bgPrimary.withValues(alpha: .8),
      ),
      icon: const Icon(Icons.arrow_back_rounded),
    ),
  );
}

class SkyArt extends StatelessWidget {
  const SkyArt(
    this.name, {
    super.key,
    this.height = 200,
    this.fit = BoxFit.contain,
  });
  final String name;
  final double height;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: double.infinity,
      height: height,
      child: Image.asset(
        'assets/images/sky_glass/$name.png',
        fit: fit,
        cacheWidth:
            (MediaQuery.sizeOf(context).width *
                    MediaQuery.devicePixelRatioOf(context))
                .round()
                .clamp(320, 1280),
        // Recover gracefully on an older cached asset bundle.
        errorBuilder: (_, _, _) => const Center(
          child: Icon(
            Icons.layers_outlined,
            size: 72,
            color: WfDashColors.tint300,
          ),
        ),
      ),
    ),
  );
}

class SkyHeading extends StatelessWidget {
  const SkyHeading(
    this.title,
    this.description, {
    super.key,
    this.center = false,
  });
  final String title;
  final String description;
  final bool center;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    children: [
      Text(
        title,
        textAlign: center ? TextAlign.center : TextAlign.start,
        style: WfDashType.pageTitle,
      ),
      const SizedBox(height: 12),
      Text(
        description,
        textAlign: center ? TextAlign.center : TextAlign.start,
        style: WfDashType.body.copyWith(color: WfDashColors.textSecondary),
      ),
    ],
  );
}

class SkyCard extends StatelessWidget {
  const SkyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: SkyVisuals.surface(),
    child: child,
  );
}

class SkyButton extends StatelessWidget {
  const SkyButton(
    this.text, {
    super.key,
    required this.onPressed,
    this.outlined = false,
    this.loading = false,
    this.icon,
    this.compact = false,
  });
  final String text;
  final VoidCallback? onPressed;
  final bool outlined;
  final bool loading;
  final Widget? icon;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final content = loading
        ? Semantics(
            label: 'Đang xử lý',
            liveRegion: true,
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: outlined ? WfDashColors.primary : WayFloTokens.bgPrimary,
              ),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[icon!, const SizedBox(width: 10)],
              Flexible(child: Text(text, textAlign: TextAlign.center)),
            ],
          );
    final style = DashVisitorVisuals.actionStyle(secondary: outlined);
    return SizedBox(
      width: double.infinity,
      child: outlined
          ? OutlinedButton(
              onPressed: loading ? null : onPressed,
              style: style,
              child: content,
            )
          : ElevatedButton(
              onPressed: loading ? null : onPressed,
              style: style,
              child: content,
            ),
    );
  }
}

class SkyInfoRow extends StatelessWidget {
  const SkyInfoRow({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });
  final IconData icon;
  final String title;
  final String description;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 52,
        height: 52,
        decoration: const BoxDecoration(
          color: WfDashColors.tint100,
          borderRadius: WfDashRadius.all,
        ),
        child: Icon(icon, color: WfDashColors.primary, size: 28),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: WfDashType.cardTitle),
            const SizedBox(height: 4),
            Text(description, style: WfDashType.caption),
          ],
        ),
      ),
    ],
  );
}

/// Natural-height tiles: no fixed aspect ratio that clips translated/large text.
class SkyOptionGrid extends StatelessWidget {
  const SkyOptionGrid({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final single =
          constraints.maxWidth < 300 ||
          MediaQuery.textScalerOf(context).scale(16) > 23;
      final width = single
          ? constraints.maxWidth
          : (constraints.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class SkyChoice extends StatelessWidget {
  const SkyChoice({
    super.key,
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.image,
  });
  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String? image;
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    label: title,
    child: Material(
      color: selected ? WfDashColors.tint100 : WayFloTokens.bgPrimary,
      borderRadius: WfDashRadius.all,
      child: InkWell(
        onTap: onTap,
        borderRadius: WfDashRadius.all,
        child: Container(
          constraints: const BoxConstraints(minHeight: 154),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: WfDashRadius.all,
            border: Border.all(
              color: selected ? WfDashColors.primary : WfDashColors.cardBorder,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Icon(
                  selected
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  color: selected ? WfDashColors.primary : WfDashInput.border,
                ),
              ),
              if (image != null)
                ClipRRect(
                  borderRadius: WfDashRadius.all,
                  child: Image.asset(
                    image!,
                    height: 96,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Icon(icon, size: 44, color: WfDashColors.primary),
                  ),
                ),
              const SizedBox(height: 10),
              Text(title, style: WfDashType.cardTitle),
            ],
          ),
        ),
      ),
    ),
  );
}
