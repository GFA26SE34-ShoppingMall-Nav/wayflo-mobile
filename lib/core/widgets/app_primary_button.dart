import 'dash_visitor_ui.dart';
import 'package:flutter/material.dart';

/// Same action implementation inside pages and root-owned overlays.
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.height = 48,
    this.backgroundColor = WayFloTokens.actionBlue,
  });
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final Color backgroundColor;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: onPressed,
      style:
          (RemainingUiTheme.active(context)
                  ? Theme.of(context).filledButtonTheme.style!
                  : DashVisitorVisuals.actionStyle(
                      danger: backgroundColor == WayFloTokens.destructive,
                    ))
              .merge(
                ElevatedButton.styleFrom(
                  minimumSize: Size(44, height < 48 ? 48 : height),
                ),
              ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: WfDashButtons.iconSize),
            const SizedBox(width: WfDashButtons.iconGap),
          ],
          Flexible(child: Text(text, textAlign: TextAlign.center)),
        ],
      ),
    ),
  );
}
