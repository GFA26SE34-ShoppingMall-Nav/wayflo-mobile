import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';

class SetupScaffold extends StatelessWidget {
  const SetupScaffold({
    super.key,
    required this.child,
    this.title,
    this.onBack,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 24),
  });

  final Widget child;
  final String? title;
  final VoidCallback? onBack;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ContinuousPageScaffold(
      backgroundColor: setupBackground,
      body: DashAssetBackdrop(
        background: 'app-soft-blue-portrait.png',
        child: SafeArea(
          child: Column(
            children: [
              if (title != null)
                SizedBox(
                  height: AppBackButton.targetSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AppBackButton(onPressed: onBack),
                      ),
                      Text(
                        title!,
                        style: WayFloTypography.button.copyWith(
                          color: setupText,
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: Padding(padding: padding, child: child),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
