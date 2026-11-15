import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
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
    child: Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: AppBackButton(
                tooltip: 'Quay lại',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 52),
              child: Text('Bước $step/$total', style: WayFloTypography.button),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 190,
          child: Row(
            children: [
              for (var index = 1; index <= total; index++) ...[
                Expanded(
                  child: Container(
                    height: 5,
                    decoration: BoxDecoration(
                      color: index <= step
                          ? WfDashColors.primary
                          : WfDashColors.track,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                if (index < total) const SizedBox(width: 5),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
