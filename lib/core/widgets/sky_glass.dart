import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';
import 'package:wayflo_mobile/app/theme/wayflo_design_tokens.dart';
export 'package:wayflo_mobile/app/theme/wayflo_design_tokens.dart';

/// Scoped to entry/auth/setup. Existing visitor and staff themes stay unchanged.
abstract final class SkyGlass {
  static ThemeData theme(BuildContext context) {
    final base = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(WfRadius.control),
      borderSide: const BorderSide(color: WfColors.borderControl),
    );
    return base.copyWith(
      scaffoldBackgroundColor: WfColors.backgroundPage,
      filledButtonTheme: FilledButtonThemeData(
        style: SkyVisuals.actionStyle(
          fontFamily: base.textTheme.bodyMedium?.fontFamily,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: SkyVisuals.actionStyle(
          fontFamily: base.textTheme.bodyMedium?.fontFamily,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: SkyVisuals.actionStyle(
          secondary: true,
          fontFamily: base.textTheme.bodyMedium?.fontFamily,
        ),
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: WfColors.actionPrimary,
        brightness: Brightness.light,
        surface: WfColors.backgroundSurface,
        error: WfColors.statusDanger,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: WfColors.textPrimary,
        displayColor: WfColors.textHeading,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: WfColors.backgroundSurface,
        hintStyle: WfType.body.copyWith(color: WfColors.textPlaceholder),
        errorStyle: WfType.caption.copyWith(color: WfColors.statusDanger),
        errorMaxLines: 3,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: WfColors.borderFocus, width: 2),
        ),
        errorBorder: border.copyWith(
          borderSide: const BorderSide(color: WfColors.statusDanger),
        ),
        focusedErrorBorder: border.copyWith(
          borderSide: const BorderSide(color: WfColors.statusDanger, width: 2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: WfColors.textLink,
          minimumSize: const Size(48, 48),
          textStyle: WfType.label.copyWith(
            fontFamily: base.textTheme.bodyMedium?.fontFamily,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: WfColors.textHeading,
          minimumSize: const Size(48, 48),
        ),
      ),
    );
  }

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
        : Icon(icon, color: WfColors.textMuted, size: 22),
    suffixIcon: suffix,
  );

  static Widget label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: WfType.label),
  );

  static Widget divider() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 20),
    child: Row(
      children: [
        Expanded(child: Divider(color: WfColors.borderDefault)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Text('Hoặc', style: WfType.bodySmall),
        ),
        Expanded(child: Divider(color: WfColors.borderDefault)),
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
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final Widget? footer;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Theme(
    data: SkyGlass.theme(context),
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: WfColors.backgroundPage,
      ),
      child: Scaffold(
        backgroundColor: WfColors.backgroundPage,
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
                    color: WfColors.backgroundPage,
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
          style: TextStyle(color: WfColors.textHeading),
        ),
        TextSpan(
          text: 'Flo',
          style: TextStyle(color: WfColors.actionPrimary),
        ),
      ],
    ),
    // Brand artwork has a fixed size, like a logo image. Content still scales.
    textScaler: TextScaler.noScaling,
    style: TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w800,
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
        backgroundColor: Colors.white.withValues(alpha: .8),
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
            color: WfColors.primitiveBlue300,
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
        style: WfType.display,
      ),
      const SizedBox(height: 12),
      Text(
        description,
        textAlign: center ? TextAlign.center : TextAlign.start,
        style: WfType.body.copyWith(color: WfColors.textSecondary),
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
                color: outlined ? WfColors.actionPrimary : WfColors.textInverse,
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
    return SizedBox(
      width: double.infinity,
      child: outlined
          ? OutlinedButton(
              onPressed: loading ? null : onPressed,
              style:
                  SkyVisuals.actionStyle(
                    secondary: true,
                    fontFamily: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.fontFamily,
                  ).merge(
                    OutlinedButton.styleFrom(
                      foregroundColor: WfColors.textLink,
                      backgroundColor: Colors.white,
                      minimumSize: Size(48, compact ? 48 : 52),
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: compact ? 10 : 14,
                      ),
                      side: const BorderSide(color: WfColors.borderControl),
                      shape: const StadiumBorder(),
                      textStyle: WfType.cardTitle.copyWith(
                        fontSize: compact ? 14 : 16,
                        fontFamily: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.fontFamily,
                      ),
                    ),
                  ),
              child: content,
            )
          : ElevatedButton(
              onPressed: loading ? null : onPressed,
              style:
                  SkyVisuals.actionStyle(
                    fontFamily: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.fontFamily,
                  ).merge(
                    ElevatedButton.styleFrom(
                      backgroundColor: WfColors.actionPrimary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: WfColors.actionDisabled,
                      disabledForegroundColor:
                          WfColors.actionDisabledForeground,
                      minimumSize: Size(48, compact ? 48 : 52),
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: compact ? 10 : 14,
                      ),
                      shape: const StadiumBorder(),
                      textStyle: WfType.cardTitle.copyWith(
                        fontSize: compact ? 14 : 16,
                        fontFamily: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.fontFamily,
                      ),
                    ),
                  ),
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
          color: WfColors.backgroundSubtle,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: WfColors.actionPrimary, size: 28),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: WfType.cardTitle),
            const SizedBox(height: 4),
            Text(description, style: WfType.bodySmall),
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
      color: selected ? WfColors.backgroundSubtle : Colors.white,
      borderRadius: BorderRadius.circular(WfRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(WfRadius.card),
        child: Container(
          constraints: const BoxConstraints(minHeight: 154),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(WfRadius.card),
            border: Border.all(
              color: selected ? WfColors.actionPrimary : WfColors.borderDefault,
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
                  color: selected
                      ? WfColors.actionPrimary
                      : WfColors.borderControl,
                ),
              ),
              if (image != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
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
                    child: Icon(icon, size: 44, color: WfColors.actionPrimary),
                  ),
                ),
              const SizedBox(height: 10),
              Text(title, style: WfType.cardTitle),
            ],
          ),
        ),
      ),
    ),
  );
}
