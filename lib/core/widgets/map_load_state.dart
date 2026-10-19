import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'map_loading_animation.dart';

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
  Widget build(BuildContext context) => MapExperienceTheme(
    child: icon == null
        ? MapLoadingAnimation(title: title, message: message)
        : ColoredBox(
            color: const Color(0xFFF7F9FC),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 40, color: const Color(0xFF92400E)),
                    const SizedBox(height: 20),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const MapText.pageTitle(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const MapText.body(color: Color(0xFF526481)),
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
