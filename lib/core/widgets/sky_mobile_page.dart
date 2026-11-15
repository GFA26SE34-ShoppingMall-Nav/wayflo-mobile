import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'continuous_page_background.dart';
import 'discovery_ui.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';

/// Shared chrome only: data, permissions and page actions remain with callers.
class SkyMobilePage extends StatelessWidget {
  const SkyMobilePage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
    this.bottom,
    this.largeHeader = false,
  });
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? action, bottom;
  final bool largeHeader;
  @override
  Widget build(BuildContext context) => DiscoveryTheme(
    child: ContinuousPageBackground(
      child: Scaffold(
        backgroundColor: WayFloTokens.transparent,
        appBar: largeHeader
            ? null
            : AppBar(
                leading: Navigator.canPop(context)
                    ? const AppBackButton()
                    : null,
                toolbarHeight: 64,
                centerTitle: false,
                title: Text(title, style: WayFloTypography.headline),
                actions: [?action, const SizedBox(width: 12)],
              ),
        body: DiscoveryBackdrop(
          child: SafeArea(
            top: largeHeader,
            bottom: false,
            child: largeHeader
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title, style: WayFloTypography.title1),
                                  if (subtitle != null) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      subtitle!,
                                      style: WayFloTypography.body.copyWith(
                                        color: WfDashColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            ?action,
                          ],
                        ),
                      ),
                      Expanded(child: child),
                    ],
                  )
                : child,
          ),
        ),
        bottomNavigationBar: bottom,
      ),
    ),
  );
}

class SkyCard extends StatelessWidget {
  const SkyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(WfDashSpace.cardPadding),
    this.color = WayFloTokens.bgPrimary,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: SkyVisuals.surface(
      color: color == WayFloTokens.bgPrimary ? null : color,
    ),
    child: child,
  );
}

class SkyAccountAvatar extends StatelessWidget {
  const SkyAccountAvatar({
    super.key,
    this.url,
    this.initials = '',
    this.size = 76,
    this.onEdit,
  });
  final String? url;
  final String initials;
  final double size;
  final VoidCallback? onEdit;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: WfDashColors.tint100,
          shape: BoxShape.circle,
          border: Border.all(color: WayFloTokens.bgPrimary, width: 3),
        ),
        clipBehavior: Clip.antiAlias,
        child: url?.isNotEmpty == true
            ? WayFloNetworkImage(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, e, s) => _fallback(),
              )
            : _fallback(),
      ),
      if (onEdit != null)
        Positioned(
          right: 0,
          bottom: 0,
          child: Material(
            color: WfDashColors.primary,
            shape: const CircleBorder(
              side: BorderSide(color: WayFloTokens.bgPrimary, width: 2),
            ),
            child: InkWell(
              onTap: onEdit,
              customBorder: const CircleBorder(),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  Icons.camera_alt_outlined,
                  size: 17,
                  color: WayFloTokens.bgPrimary,
                ),
              ),
            ),
          ),
        ),
    ],
  );
  Widget _fallback() => Center(
    child: initials.isEmpty
        ? Icon(
            Icons.person_outline_rounded,
            size: size * .45,
            color: WfDashColors.primary,
          )
        : Text(
            initials,
            style: TextStyle(
              fontSize: size * .3,
              fontWeight: WayFloTypography.semibold,
              color: WfDashColors.primary,
            ),
          ),
  );
}

class SkyMenuRow extends StatelessWidget {
  const SkyMenuRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(WfDashRadius.base),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: WayFloTypography.button.copyWith(
                    color: WfDashColors.text,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: WayFloTypography.body.copyWith(
                    color: WfDashColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.chevron_right_rounded,
            size: 21,
            color: WfDashColors.textSecondary,
          ),
        ],
      ),
    ),
  );
}
