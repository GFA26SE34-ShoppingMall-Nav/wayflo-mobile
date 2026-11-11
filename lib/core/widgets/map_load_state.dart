import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'wayflo_loading.dart';

/// A neutral placeholder, never fabricated floor/POI data or stale routes.
class MapLoadState extends StatelessWidget {
  const MapLoadState({
    super.key,
    required this.title,
    required this.message,
    this.icon,
    this.onRetry,
  });
  final String title, message;
  final IconData? icon;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => DashVisitorTheme(
    child: icon == null
        ? ColoredBox(
            color: WayFloTokens.bgTint,
            child: WayFloLoading(label: title),
          )
        : ColoredBox(
            color: WayFloTokens.bgTint,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 40, color: WayFloTokens.warningText),
                    const SizedBox(height: 20),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: WayFloTypography.title1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: WayFloTypography.body.copyWith(
                        color: WayFloTokens.textMuted,
                      ),
                    ),
                    if (onRetry != null) ...[
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: onRetry,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(120, 48),
                        ),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
  );
}
