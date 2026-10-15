import 'package:flutter/material.dart';
import 'discovery_ui.dart';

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
    child: Scaffold(
      backgroundColor: WfColors.backgroundPage,
      appBar: largeHeader
          ? null
          : AppBar(
              toolbarHeight: 64,
              centerTitle: false,
              title: Text(
                title,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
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
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: WfType.pageTitle),
                                if (subtitle != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    subtitle!,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.5,
                                      color: WfColors.textSecondary,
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
  );
}

class SkyCard extends StatelessWidget {
  const SkyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = Colors.white,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: WfColors.borderDefault),
      boxShadow: const [
        BoxShadow(
          color: Color(0x06101B3B),
          blurRadius: 16,
          offset: Offset(0, 5),
        ),
      ],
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
          color: WfColors.backgroundSubtle,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
        ),
        clipBehavior: Clip.antiAlias,
        child: url?.isNotEmpty == true
            ? Image.network(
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
            color: WfColors.actionPrimary,
            shape: const CircleBorder(
              side: BorderSide(color: Colors.white, width: 2),
            ),
            child: InkWell(
              onTap: onEdit,
              customBorder: const CircleBorder(),
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(
                  Icons.camera_alt_outlined,
                  size: 17,
                  color: Colors.white,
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
            color: WfColors.actionPrimary,
          )
        : Text(
            initials,
            style: TextStyle(
              fontSize: size * .3,
              fontWeight: FontWeight.w700,
              color: WfColors.actionPrimary,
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
    borderRadius: BorderRadius.circular(14),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          DiscoveryIcon(icon: icon),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: WfColors.textHeading,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: WfColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.chevron_right_rounded,
            size: 21,
            color: WfColors.textSecondary,
          ),
        ],
      ),
    ),
  );
}
