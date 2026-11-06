import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/features/onboarding/presentation/widgets/approved_entry_background.dart';

/// Scoped auth presentation. Callbacks, requests and navigation remain in pages.
class SkyAuthBackground extends StatelessWidget {
  const SkyAuthBackground({super.key});
  @override
  Widget build(BuildContext context) => const ColoredBox(
    key: ValueKey('entry-background-tint'),
    color: WayFloTokens.bgTint,
    child: ApprovedEntryBackground(),
  );
}

class SkyAuthHeader extends StatelessWidget {
  const SkyAuthHeader({super.key});
  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                'assets/backgrounds/entry/approved-navigation-mark.png',
                width: 24,
                height: 24,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: DashEntryBrand(size: 22, color: WayFloTokens.ink),
            ),
          ],
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: IconButton(
          tooltip: 'Quay lại',
          onPressed: () => Navigator.of(context).maybePop(),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
      ),
    ],
  );
}

class SkyAuthHeading extends StatelessWidget {
  const SkyAuthHeading(this.title, this.description, {super.key});
  final String title, description;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: WayFloTypography.title1,
        ),
        const SizedBox(height: 8),
        Text(
          description,
          textAlign: TextAlign.center,
          style: WayFloTypography.caption,
        ),
      ],
    ),
  );
}

class SkyAuthButton extends StatelessWidget {
  const SkyAuthButton(
    this.label, {
    super.key,
    this.onPressed,
    this.outlined = false,
    this.loading = false,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool outlined, loading;
  final Widget? icon;
  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) ...[
          CupertinoActivityIndicator(
            radius: 9,
            color: outlined ? WayFloTokens.brandBlue : WayFloTokens.bgPrimary,
            animating: !MediaQuery.disableAnimationsOf(context),
          ),
          const SizedBox(width: 10),
        ] else if (icon != null) ...[
          icon!,
          const SizedBox(width: 10),
        ],
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    final style = ElevatedButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      elevation: 0,
      backgroundColor: outlined
          ? WayFloTokens.mediaLabelMuted
          : WayFloTokens.brandBlue,
      foregroundColor: outlined ? WayFloTokens.ink : WayFloTokens.bgPrimary,
      disabledBackgroundColor: loading ? WayFloTokens.brandBlue : null,
      disabledForegroundColor: loading ? WayFloTokens.bgPrimary : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      textStyle: WayFloTypography.button,
      shape: const RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusControl,
      ),
      side: outlined
          ? const BorderSide(color: WayFloTokens.selectedFill)
          : BorderSide.none,
    );
    return SizedBox(
      width: double.infinity,
      child: outlined
          ? OutlinedButton(
              style: style,
              onPressed: loading ? null : onPressed,
              child: content,
            )
          : ElevatedButton(
              style: style,
              onPressed: loading ? null : onPressed,
              child: content,
            ),
    );
  }
}
