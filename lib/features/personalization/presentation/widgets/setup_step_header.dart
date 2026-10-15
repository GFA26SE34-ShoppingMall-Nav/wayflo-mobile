import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/sky_glass.dart';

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
  Widget build(BuildContext context) => Semantics(
    label: 'Bước $step trên $total',
    child: Row(
      children: [
        Text('Bước $step/$total', style: WfType.label),
        const SizedBox(width: 16),
        for (var index = 1; index <= total; index++) ...[
          Expanded(
            child: Container(
              height: 5,
              decoration: BoxDecoration(
                color: index <= step
                    ? WfColors.actionPrimary
                    : WfColors.primitiveBlue100,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          if (index < total) const SizedBox(width: 5),
        ],
      ],
    ),
  );
}
