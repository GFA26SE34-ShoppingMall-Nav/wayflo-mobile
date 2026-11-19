import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'liquid_glass_surface.dart';

/// Shared back control for full pages, sheets and map overlays.
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    this.onPressed,
    this.tooltip = 'Quay lại',
    this.enabled = true,
    this.raised = false,
  });
  final VoidCallback? onPressed;
  final String tooltip;
  final bool enabled;
  final bool raised;

  static const double targetSize = WayFloTokens.mapControlSize;

  @override
  Widget build(BuildContext context) => Center(
    widthFactor: 1,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: targetSize,
        maxHeight: targetSize,
      ),
      child: AspectRatio(
        aspectRatio: 1,
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(targetSize / 2),
          blurSigma: 22,
          boxShadow: raised ? WayFloTokens.shadowRaisedControl : null,
          child: Material(
            type: MaterialType.transparency,
            child: IconButton(
              tooltip: tooltip,
              onPressed: enabled
                  ? onPressed ?? () => Navigator.maybePop(context)
                  : null,
              style: IconButton.styleFrom(
                foregroundColor: WayFloTokens.brandBlue,
                disabledForegroundColor: WayFloTokens.disabledLabel,
                shape: const CircleBorder(),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                overlayColor: WayFloTokens.brandBlue,
              ),
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: WayFloTokens.space20,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
