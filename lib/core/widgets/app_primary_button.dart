import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';

class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.height = 48,
    this.backgroundColor = AppColors.primary,
  });

  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: height),
      child: ElevatedButton(
        onPressed: onPressed,
        style:
            SkyVisuals.actionStyle(
              fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
              danger: backgroundColor == AppColors.error,
            ).merge(
              ElevatedButton.styleFrom(
                backgroundColor: backgroundColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primaryDisabled,
                disabledForegroundColor: AppColors.textMuted,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                shape: const StadiumBorder(),
              ),
            ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 7),
              Icon(icon, size: 19),
            ],
          ],
        ),
      ),
    );
  }
}
