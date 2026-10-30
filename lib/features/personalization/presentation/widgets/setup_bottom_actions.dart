import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/dash_setup_ui.dart';

class SetupBottomActions extends StatelessWidget {
  const SetupBottomActions({
    super.key,
    required this.primaryText,
    required this.onPrimary,
    this.onBack,
    this.primaryEnabled = true,
    this.horizontal = false,
  });
  final String primaryText;
  final VoidCallback onPrimary;
  final VoidCallback? onBack;
  final bool primaryEnabled;
  final bool horizontal;
  @override
  Widget build(BuildContext context) {
    if (horizontal && onBack != null) {
      return Row(
        children: [
          Expanded(
            flex: 2,
            child: DashSetupButton(
              'Quay lại',
              outlined: true,
              onPressed: onBack,
            ),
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
        if (onBack != null)
          TextButton(onPressed: onBack, child: const Text('Quay lại')),
      ],
    );
  }
}
