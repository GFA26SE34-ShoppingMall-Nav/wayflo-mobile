import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wayflo_mobile/app/theme/wayflo_design_tokens.dart';

/// Matches the actual base source's TileJSON attribution, without an info icon.
class HomeMapAttribution extends StatelessWidget {
  const HomeMapAttribution({super.key, this.onOpen});
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed:
        onOpen ??
        () async {
          await launchUrl(
            Uri.parse('https://www.goong.io/'),
            mode: LaunchMode.externalApplication,
          );
        },
    style: TextButton.styleFrom(
      foregroundColor: WfColors.textSecondary,
      backgroundColor: Colors.white.withValues(alpha: .88),
      minimumSize: const Size(48, 28),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
    ),
    child: const Text('© Goong Maps'),
  );
}
