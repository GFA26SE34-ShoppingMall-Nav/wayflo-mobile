import 'dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'dash_entry.dart';
export 'dash_entry.dart';

/// Scoped account chrome. Does not change Visitor/Staff shells or global theme.
class DashProfilePage extends StatelessWidget {
  const DashProfilePage({
    super.key,
    required this.title,
    required this.child,
    required this.background,
    this.subtitle,
    this.backdrop,
    this.bottom,
    this.largeHeader = false,
    this.calm = false,
    this.backgroundAlignment = Alignment.topCenter,
  });
  final String title, background;
  final Alignment backgroundAlignment;
  final String? subtitle;
  final Widget? backdrop;
  final Widget child;
  final Widget? bottom;
  final bool largeHeader;
  final bool calm;

  @override
  Widget build(BuildContext context) {
    final theme = DashVisitorTheme.themeData(Theme.of(context), modern: true);
    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: calm
            ? const Color(0xFFF7F9FC)
            : WfDashColors.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              key: const ValueKey('profile-background'),
              left: 0,
              right: 0,
              top: 0,
              height: MediaQuery.sizeOf(context).height,
              child:
                  backdrop ??
                  DashAssetBackdrop(
                    background: background,
                    child: const SizedBox.expand(),
                  ),
            ),
            SafeArea(
              bottom: bottom == null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.all(calm ? 20 : 16),
                    child: Row(
                      children: [
                        if (!largeHeader) ...[
                          IconButton(
                            tooltip: 'Quay lại',
                            onPressed: () => Navigator.maybePop(context),
                            icon: const Icon(
                              Icons.arrow_back,
                              color: WfDashColors.text,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: largeHeader
                                    ? WfDashType.pageTitle
                                    : WfDashType.cardTitle,
                              ),
                              if (subtitle != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  subtitle!,
                                  style: WfDashType.body.copyWith(
                                    color: WfDashColors.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: child),
                  if (bottom != null)
                    ColoredBox(
                      color: backdrop == null
                          ? WfDashColors.glassTint
                          : Colors.transparent,
                      child: bottom!,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DashProfileCard extends StatelessWidget {
  const DashProfileCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: WayFloTokens.bgPrimary,
      borderRadius: WayFloTokens.radiusCard,
      border: Border.all(color: WayFloTokens.borderSubtle),
      boxShadow: WayFloTokens.shadowSoft,
    ),
    child: child,
  );
}

class DashProfileSection extends StatelessWidget {
  const DashProfileSection(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 10, left: 4),
    child: Text(
      title,
      style: WfDashType.body.copyWith(
        color: WayFloTokens.textSecondary,
        fontWeight: FontWeight.w600,
        letterSpacing: .1,
      ),
    ),
  );
}

class DashProfileMenu extends StatelessWidget {
  const DashProfileMenu({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.compact = false,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;
  final bool compact;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: WayFloTokens.radiusButton,
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 11 : 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: WayFloTokens.brandBlue.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: WayFloTokens.brandBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: WfDashType.body.copyWith(
                    color: WayFloTokens.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WfDashType.caption.copyWith(
                      color: WayFloTokens.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.chevron_right_rounded,
            size: 22,
            color: WayFloTokens.textSecondary,
          ),
        ],
      ),
    ),
  );
}

class DashProfileAvatar extends StatelessWidget {
  const DashProfileAvatar({
    super.key,
    this.url,
    this.initials = 'WF',
    this.size = 72,
    this.onEdit,
  });
  final String? url;
  final String initials;
  final double size;
  final VoidCallback? onEdit;
  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        initials,
        style: WfDashType.cardTitle.copyWith(
          fontSize: size * .3,
          color: WfDashColors.primary,
        ),
      ),
    );
    return Semantics(
      button: onEdit != null,
      label: onEdit != null ? 'Đổi ảnh đại diện' : 'Ảnh đại diện',
      child: InkWell(
        onTap: onEdit,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipOval(
                  child: ColoredBox(
                    color: WfDashColors.tint100,
                    child: url?.isNotEmpty == true
                        ? Image.network(
                            url!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, error, stack) => fallback,
                          )
                        : fallback,
                  ),
                ),
              ),
              if (onEdit != null)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: WfDashColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.edit_outlined,
                      color: Colors.white,
                      size: 14,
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

class DashProfileState extends StatelessWidget {
  const DashProfileState({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
  });
  final String title, message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => DashProfileCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, color: WfDashColors.primary, size: 24),
        const SizedBox(height: 12),
        Text(title, style: WfDashType.cardTitle),
        const SizedBox(height: 8),
        Text(
          message,
          style: WfDashType.body.copyWith(color: WfDashColors.textSecondary),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 16),
          DashEntryButton('Thử lại', outlined: true, onPressed: onRetry),
        ],
      ],
    ),
  );
}

Future<bool> confirmDashLogout(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: const RoundedRectangleBorder(borderRadius: WfDashRadius.all),
        title: const Text('Đăng xuất?'),
        content: const Text('Phiên đăng nhập trên thiết bị này sẽ được đóng.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    ) ==
    true;
