import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/dash_setup_ui.dart';

class SetupBottomActions extends StatelessWidget {
  const SetupBottomActions({
    super.key,
    required this.primaryText,
    required this.onPrimary,
    this.onSkip,
    this.primaryEnabled = true,
    this.horizontal = false,
  });
  final String primaryText;
  final VoidCallback onPrimary;
  final VoidCallback? onSkip;
  final bool primaryEnabled;
  final bool horizontal;
  @override
  Widget build(BuildContext context) {
    if (horizontal && onSkip != null) {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: DashSetupButton('Bỏ qua', outlined: true, onPressed: onSkip),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: DashSetupButton(
              primaryText,
              onPressed: primaryEnabled ? onPrimary : null,
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        DashSetupButton(
          primaryText,
          onPressed: primaryEnabled ? onPrimary : null,
        ),
        if (onSkip != null)
          TextButton(onPressed: onSkip, child: const Text('Bỏ qua')),
      ],
    );
  }
}
