import 'package:flutter/material.dart';
import 'app_feedback.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';
import 'package:wayflo_mobile/core/widgets/sky_glass.dart';
export 'package:wayflo_mobile/app/theme/wayflo_design_tokens.dart';

/// Shared, scoped styling for discovery screens; does not alter API or viewers.
class DiscoveryTheme extends StatelessWidget {
  const DiscoveryTheme({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = SkyGlass.theme(context);
    final fontFamily = base.textTheme.bodyMedium?.fontFamily;
    return Theme(
      data: base.copyWith(
        colorScheme: base.colorScheme.copyWith(
          primary: WfColors.actionPrimary,
          onPrimary: Colors.white,
          primaryContainer: WfColors.backgroundSubtle,
          onPrimaryContainer: WfColors.actionPrimary,
          secondary: WfColors.actionPrimary,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: WfColors.backgroundPage,
          surfaceTintColor: Colors.transparent,
          foregroundColor: WfColors.textHeading,
          elevation: 0,
          titleTextStyle: WfType.appBar.copyWith(fontFamily: fontFamily),
          centerTitle: false,
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: SkyVisuals.actionStyle(fontFamily: fontFamily),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: SkyVisuals.actionStyle(
            secondary: true,
            fontFamily: fontFamily,
          ),
        ),
        chipTheme: base.chipTheme.copyWith(
          backgroundColor: Colors.white,
          selectedColor: WfColors.actionPrimary,
          secondarySelectedColor: WfColors.actionPrimary,
          labelStyle: WfType.label.copyWith(fontFamily: fontFamily),
          secondaryLabelStyle: WfType.label.copyWith(
            color: Colors.white,
            fontFamily: fontFamily,
          ),
          checkmarkColor: Colors.white,
          side: const BorderSide(color: WfColors.borderDefault),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          showCheckmark: false,
        ),
        inputDecorationTheme: base.inputDecorationTheme.copyWith(
          hintStyle: WfType.bodySmall.copyWith(color: WfColors.textPlaceholder),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
        ),
      ),
      child: child,
    );
  }
}

class DiscoveryBackdrop extends StatelessWidget {
  const DiscoveryBackdrop({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => SkyBackdrop(child: child);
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
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      gradient: const LinearGradient(
        colors: [WfColors.backgroundSubtle, Color(0xFFDCEBFF)],
      ),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: WfType.sectionTitle),
              const SizedBox(height: 8),
              Text(subtitle, style: WfType.bodySmall),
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
      color: WfColors.backgroundSubtle,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(icon, size: size * .5, color: WfColors.actionPrimary),
  );
}

class DiscoveryNotice extends StatelessWidget {
  const DiscoveryNotice(this.text, {super.key, this.danger = false});
  final String text;
  final bool danger;
  @override
  Widget build(BuildContext context) => AppInlineNotice(text, error: danger);
}
