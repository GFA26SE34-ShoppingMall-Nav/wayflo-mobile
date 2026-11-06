import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';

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
          width: WayFloTokens.sheetHandleWidth,
          height: WayFloTokens.space4,
          decoration: BoxDecoration(
            color: WfDashColors.cardBorder,
            borderRadius: WfDashRadius.all,
          ),
        ),
      ),
    ),
  );
}
