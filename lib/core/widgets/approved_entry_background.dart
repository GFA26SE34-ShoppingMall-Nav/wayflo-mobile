import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';

/// Sky textures extracted from the user-approved artwork; no baked UI text.
class ApprovedEntryBackground extends StatelessWidget {
  const ApprovedEntryBackground({super.key});
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              WayFloTokens.successFill,
              WayFloTokens.bgTint,
              WayFloTokens.selectedFill,
            ],
            stops: [0, .55, 1],
          ),
        ),
      ),
      Align(
        alignment: Alignment.topCenter,
        child: FractionallySizedBox(
          heightFactor: .38,
          widthFactor: 1,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [WayFloTokens.bgPrimary, WayFloTokens.transparent],
            ).createShader(r),
            child: Image.asset(
              'assets/backgrounds/entry/approved-sky-top.png',
              fit: BoxFit.fill,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: FractionallySizedBox(
          heightFactor: .35,
          widthFactor: 1,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [WayFloTokens.transparent, WayFloTokens.bgPrimary],
            ).createShader(r),
            child: Image.asset(
              'assets/backgrounds/entry/approved-sky-bottom.png',
              fit: BoxFit.fill,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    ],
  );
}

class IndoorMapSheetBackground extends StatelessWidget {
  const IndoorMapSheetBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: height,
        maxHeight: height,
        child: RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ApprovedEntryBackground(),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: WayFloTokens.controlHeight * 5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        WayFloTokens.bgTint,
                        WayFloTokens.bgTint,
                        WayFloTokens.bgTint.withValues(alpha: 0),
                      ],
                      stops: const [0, .7, 1],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
