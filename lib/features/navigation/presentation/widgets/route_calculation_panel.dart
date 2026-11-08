import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';

/// Loading and recoverable failure in the route overview, above the map.
class RouteCalculationPanel extends StatelessWidget {
  const RouteCalculationPanel({
    super.key,
    this.error,
    required this.onRetry,
    required this.onChange,
  });
  final String? error;
  final VoidCallback onRetry, onChange;

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      colorScheme: Theme.of(
        context,
      ).colorScheme.copyWith(surfaceContainerHighest: WayFloTokens.loadingFill),
    ),
    child: Material(
      color: WayFloTokens.bgPrimary,
      borderRadius: WayFloTokens.radiusSheet,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .45,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(WayFloTokens.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Center(child: WayFloSkeleton(width: 36, height: 4)),
                const SizedBox(height: WayFloTokens.space16),
                if (error == null)
                  Semantics(
                    label: 'Đang tính lộ trình',
                    liveRegion: true,
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: .65,
                          child: WayFloSkeleton(height: 22),
                        ),
                        SizedBox(height: WayFloTokens.space8),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: .4,
                          child: WayFloSkeleton(height: 16),
                        ),
                        SizedBox(height: WayFloTokens.space8),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: .5,
                          child: WayFloSkeleton(height: 14),
                        ),
                        SizedBox(height: WayFloTokens.space16),
                        WayFloSkeleton(height: 48),
                      ],
                    ),
                  )
                else ...[
                  const Text(
                    'Chưa tìm được lộ trình',
                    style: WayFloTypography.headline,
                  ),
                  const SizedBox(height: WayFloTokens.space8),
                  Text(error!, style: WayFloTypography.body),
                  const SizedBox(height: WayFloTokens.space12),
                  FilledButton(
                    onPressed: onRetry,
                    child: const Text('Thử lại'),
                  ),
                  TextButton(
                    onPressed: onChange,
                    child: const Text('Sửa lộ trình'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
