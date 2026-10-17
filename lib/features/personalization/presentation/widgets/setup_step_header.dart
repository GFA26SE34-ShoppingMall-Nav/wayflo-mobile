import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';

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
        Text('Bước $step/$total', style: WfDashType.button),
        const SizedBox(width: 16),
        for (var index = 1; index <= total; index++) ...[
          Expanded(
            child: Container(
              height: 5,
              decoration: BoxDecoration(
                color: index <= step
                    ? WfDashColors.primary
                    : WfDashColors.track,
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
