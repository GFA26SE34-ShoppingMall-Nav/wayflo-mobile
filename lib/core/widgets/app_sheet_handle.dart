import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_design_tokens.dart';

/// Visual only. The parent retains its drag/scroll/close behaviour.
class AppSheetHandle extends StatelessWidget {
  const AppSheetHandle({super.key, this.height = 28});
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: height,
      child: Center(
        child: Container(
          width: WfSize.dragHandleWidth,
          height: WfSize.dragHandleHeight,
          decoration: BoxDecoration(
            color: WfDashColors.cardBorder,
            borderRadius: WfDashRadius.all,
          ),
        ),
      ),
    ),
  );
}
