import 'package:flutter/material.dart';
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
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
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
          style: FilledButton.styleFrom(
            backgroundColor: WfColors.actionPrimary,
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            textStyle: WfType.button.copyWith(fontFamily: fontFamily),
            shape: shape,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: WfColors.actionPrimary,
            backgroundColor: Colors.white,
            side: const BorderSide(color: WfColors.borderDefault),
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            textStyle: WfType.button.copyWith(fontFamily: fontFamily),
            shape: shape,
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
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          WfColors.backgroundSubtle,
          WfColors.backgroundPage,
          Colors.white,
        ],
      ),
    ),
    child: child,
  );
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
        const SizedBox(width: 12),
        DiscoveryIcon(icon: icon, size: 56),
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
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: danger
          ? WfColors.statusDangerBackground
          : WfColors.backgroundSubtle,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: WfColors.borderDefault),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          danger ? Icons.block_outlined : Icons.info_outline,
          size: 20,
          color: danger ? WfColors.statusDanger : WfColors.actionPrimary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: WfType.caption.copyWith(
              color: danger ? WfColors.statusDanger : WfColors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}
