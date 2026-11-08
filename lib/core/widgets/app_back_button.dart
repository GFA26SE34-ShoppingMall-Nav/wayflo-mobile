import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'liquid_glass_surface.dart';

/// Shared glass back control for full pages, sheets and map overlays.
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    this.onPressed,
    this.tooltip = 'Quay lại',
    this.enabled = true,
  });
  final VoidCallback? onPressed;
  final String tooltip;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Center(
    widthFactor: 1,
    heightFactor: 1,
    child: LiquidGlassSurface(
      borderRadius: const BorderRadius.all(
        Radius.circular(WayFloTokens.mapControlSize / 2),
      ),
      child: SizedBox.square(
        dimension: WayFloTokens.mapControlSize,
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
          ),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: WayFloTokens.space20,
          ),
        ),
      ),
    ),
  );
}
