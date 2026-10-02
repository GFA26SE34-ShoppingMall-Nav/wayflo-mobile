import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_theme.dart';

class SetupStepHeader extends StatelessWidget {
  const SetupStepHeader({
    super.key,
    required this.step,
    required this.total,
    required this.trailing,
  });

  final int step;
  final int total;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'BƯỚC $step / $total',
              style: const TextStyle(
                color: setupMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              trailing,
              style: const TextStyle(
                color: setupBlue,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          children: List.generate(
            total,
            (index) => Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: index == total - 1 ? 0 : 5),
                decoration: BoxDecoration(
                  color: index < step ? setupBlue : const Color(0xFFD9E5FA),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
