import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';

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
  Widget build(BuildContext context) => Material(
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
              const Center(child: AppSheetHandle()),
              const SizedBox(height: WayFloTokens.space16),
              if (error == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: WayFloTokens.space24),
                  child: WayFloLoading(label: 'Đang tính lộ trình…'),
                )
              else ...[
                const Text(
                  'Chưa tìm được lộ trình',
                  style: WayFloTypography.headline,
                ),
                const SizedBox(height: WayFloTokens.space8),
                Text(error!, style: WayFloTypography.body),
                const SizedBox(height: WayFloTokens.space12),
                FilledButton(onPressed: onRetry, child: const Text('Thử lại')),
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
  );
}
