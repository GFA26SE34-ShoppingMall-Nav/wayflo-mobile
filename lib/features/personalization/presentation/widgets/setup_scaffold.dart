import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_theme.dart';

class SetupScaffold extends StatelessWidget {
  const SetupScaffold({
    super.key,
    required this.child,
    this.title,
    this.onBack,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 22),
  });

  final Widget child;
  final String? title;
  final VoidCallback? onBack;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: setupBackground,
      body: SafeArea(
        child: Column(
          children: [
            if (title != null)
              SizedBox(
                height: 52,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AppBackButton(onPressed: onBack),
                    ),
                    Text(
                      title!,
                      style: const TextStyle(
                        color: setupText,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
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
    );
  }
}
