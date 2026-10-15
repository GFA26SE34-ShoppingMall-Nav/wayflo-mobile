import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/sky_glass.dart';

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
            child: SkyButton('Bỏ qua', outlined: true, onPressed: onSkip),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: SkyButton(
              primaryText,
              onPressed: primaryEnabled ? onPrimary : null,
            ),
          ),
        ],
      );
    }
    return Column(
      children: [
        SkyButton(primaryText, onPressed: primaryEnabled ? onPrimary : null),
        if (onSkip != null)
          TextButton(onPressed: onSkip, child: const Text('Bỏ qua')),
      ],
    );
  }
}
