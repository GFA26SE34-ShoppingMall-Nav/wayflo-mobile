import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_theme.dart';

class SetupBottomActions extends StatelessWidget {
  const SetupBottomActions({
    super.key,
    required this.primaryText,
    required this.onPrimary,
    this.onSkip,
    this.primaryEnabled = true,
  });

  final String primaryText;
  final VoidCallback onPrimary;
  final VoidCallback? onSkip;
  final bool primaryEnabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (onSkip != null) ...[
          SizedBox(
            width: 86,
            height: 50,
            child: TextButton(
              onPressed: onSkip,
              child: const Text(
                'Bỏ qua',
                style: TextStyle(
                  color: setupMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: AppPrimaryButton(
            text: primaryText,
            onPressed: primaryEnabled ? onPrimary : null,
          ),
        ),
      ],
    );
  }
}
