import 'package:flutter/material.dart';
import 'mall_setup_background.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

class DashSetupBack extends StatelessWidget {
  const DashSetupBack({super.key});
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: IconButton(
      tooltip: 'Quay lại',
      onPressed: () => Navigator.of(context).maybePop(),
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: WfDashColors.text,
        backgroundColor: WfDashColors.glass,
        shape: const RoundedRectangleBorder(
          borderRadius: WayFloTokens.radiusCard,
        ),
      ),
      icon: const Icon(Icons.arrow_back_rounded),
    ),
  );
}

/// Setup uses the same dashboard controls without changing its navigation flow.
class DashSetupPage extends StatelessWidget {
  const DashSetupPage({
    super.key,
    required this.child,
    required this.background,
    this.footer,
    this.plainBackground = false,
    this.centerContent = false,
  });
  final Widget child;
  final Widget? footer;
  final String background;
  final bool plainBackground;
  final bool centerContent;
  @override
  Widget build(BuildContext context) => DashVisitorTheme(
    child: DashEntryPage(
      background: background,
      backgroundLayer: const MallSetupBackground(),
      plainBackground: plainBackground,
      centerContent: centerContent,
      backgroundOpacity: 1,
      footer: footer,
      child: child,
    ),
  );
}

/// A compact, code-native mark keeps the artwork behind the content rather
/// than placing a second rectangular illustration on top of it.
class DashSetupEmblem extends StatelessWidget {
  const DashSetupEmblem(this.icon, {super.key});
  final IconData icon;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 24),
      child: Center(
        child: Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            gradient: WfDashButtons.primary,
            borderRadius: WayFloTokens.radiusCard,
            boxShadow: WfDashShadows.card,
          ),
          child: Icon(icon, size: 34, color: WayFloTokens.bgPrimary),
        ),
      ),
    ),
  );
}

class DashSetupHeading extends StatelessWidget {
  const DashSetupHeading(
    this.title,
    this.description, {
    super.key,
    this.center = false,
  });
  final String title, description;
  final bool center;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: center
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: WayFloTypography.title1,
        textAlign: center ? TextAlign.center : TextAlign.start,
      ),
      const SizedBox(height: 8),
      Text(
        description,
        style: WayFloTypography.body.copyWith(
          color: WfDashColors.textSecondary,
        ),
        textAlign: center ? TextAlign.center : TextAlign.start,
      ),
    ],
  );
}

class DashSetupButton extends StatelessWidget {
  const DashSetupButton(
    this.text, {
    super.key,
    required this.onPressed,
    this.outlined = false,
    this.loading = false,
  });
  final String text;
  final VoidCallback? onPressed;
  final bool outlined, loading;
  @override
  Widget build(BuildContext context) {
    final style = ElevatedButton.styleFrom(
      minimumSize: const Size(double.infinity, 52),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      elevation: 0,
      shadowColor: WayFloTokens.transparent,
      backgroundColor: WayFloTokens.brandBlue,
      foregroundColor: WayFloTokens.bgPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: WayFloTypography.button,
    );
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) ...[
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
        ],
        Flexible(child: Text(text, textAlign: TextAlign.center)),
      ],
    );
    return SizedBox(
      width: double.infinity,
      child: outlined
          ? OutlinedButton(
              onPressed: loading ? null : onPressed,
              style: style.copyWith(
                backgroundColor: const WidgetStatePropertyAll(
                  WayFloTokens.transparent,
                ),
                foregroundColor: const WidgetStatePropertyAll(
                  WayFloTokens.brandBlue,
                ),
                side: const WidgetStatePropertyAll(
                  BorderSide(color: WayFloTokens.brandBlue),
                ),
              ),
              child: child,
            )
          : ElevatedButton(
              onPressed: loading ? null : onPressed,
              style: style,
              child: child,
            ),
    );
  }
}

class DashSetupInfoRow extends StatelessWidget {
  const DashSetupInfoRow({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });
  final IconData icon;
  final String title, description;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: WfDashColors.tint100,
          borderRadius: WayFloTokens.radiusCard,
        ),
        child: Icon(icon, size: 22, color: WfDashColors.primary),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: WayFloTypography.headline),
            const SizedBox(height: 4),
            Text(
              description,
              style: WayFloTypography.body.copyWith(
                color: WfDashColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
