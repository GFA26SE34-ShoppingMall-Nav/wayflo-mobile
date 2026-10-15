import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/start_point_source.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/nav_theme.dart';

/// Where to start from and how to go. Pops with true once a route is found.
class RouteSetupPage extends StatelessWidget {
  const RouteSetupPage({
    super.key,
    required this.controller,
    required this.sources,
  });

  final RouteController controller;
  final List<StartPointSource> sources;

  Future<void> _choose(BuildContext context, StartPointSource source) async {
    if (!source.available) {
      AppTopNotification.showInfo(
        context,
        source.unavailableMessage ?? 'Chưa dùng được.',
      );
      return;
    }
    final point = await source.pick(context);
    if (point != null) controller.setStart(point);
  }

  Future<void> _search(BuildContext context) async {
    if (await controller.findRoute() && context.mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final loading = controller.status == RouteStatus.loading;
        final start = controller.start;
        return DiscoveryTheme(
          child: Scaffold(
            backgroundColor: WfColors.backgroundPage,
            appBar: AppBar(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              foregroundColor: NavColors.ink,
              elevation: 0.5,
              title: const Text(
                'Chỉ đường',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const Text('Thiết lập lộ trình', style: WfType.sectionTitle),
                const SizedBox(height: 4),
                const Text(
                  'Chọn điểm đi, điểm đến và cách di chuyển',
                  style: WfType.bodySmall,
                ),
                const SizedBox(height: 16),
                const _Caption('Điểm bắt đầu'),
                if (start != null)
                  _PlaceCard(
                    icon: Icons.my_location_rounded,
                    color: NavColors.blue,
                    caption: 'Bạn đang ở',
                    title: start.title,
                    subtitle: start.subtitle,
                    trailing: TextButton(
                      onPressed: loading
                          ? null
                          : () => controller.setStart(null),
                      child: const Text('Đổi'),
                    ),
                  ),
                const SizedBox(height: 14),
                _PlaceCard(
                  icon: Icons.location_on_outlined,
                  color: NavColors.blue,
                  caption: 'Điểm đến',
                  title: controller.destination.name,
                  subtitle: controller.destination.floorTitle,
                ),
                const SizedBox(height: 14),
                for (final source in sources)
                  _SourceTile(
                    source: source,
                    onTap: () => _choose(context, source),
                  ),
                const SizedBox(height: 20),
                const _Caption('Cách đi'),
                for (final mode in RouteMode.values)
                  _ModeTile(
                    mode: mode,
                    selected: mode == controller.mode,
                    onTap: loading ? null : () => controller.setMode(mode),
                  ),
              ],
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (controller.status == RouteStatus.error)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 18,
                              color: NavColors.red,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                controller.errorMessage ??
                                    'Không thể tìm đường.',
                                style: const TextStyle(
                                  color: NavColors.red,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    FilledButton(
                      onPressed: controller.canSearch
                          ? () => _search(context)
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: NavColors.blue,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              controller.status == RouteStatus.error
                                  ? 'Thử lại'
                                  : 'Xem lộ trình',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: NavColors.muted,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.icon,
    required this.color,
    required this.caption,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final Color color;
  final String caption;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NavColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NavColors.line),
      ),
      child: Row(
        children: [
          NavBadge(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  caption,
                  style: const TextStyle(color: NavColors.muted, fontSize: 11),
                ),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: NavColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (subtitle case final text? when text.isNotEmpty)
                  Text(
                    text,
                    style: const TextStyle(
                      color: NavColors.muted,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.source, required this.onTap});

  final StartPointSource source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final available = source.available;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Opacity(
          opacity: available ? 1 : 0.6,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: NavColors.line),
            ),
            child: Row(
              children: [
                NavBadge(source.icon),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        source.label,
                        style: const TextStyle(
                          color: NavColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        source.hint,
                        style: const TextStyle(
                          color: NavColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (available)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: NavColors.muted,
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: NavColors.tint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Sắp có',
                      style: TextStyle(
                        color: NavColors.blue,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final RouteMode mode;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? NavColors.tint : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? NavColors.blue : NavColors.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? NavColors.blue : NavColors.muted,
                size: 20,
              ),
              const SizedBox(width: 10),
              Icon(
                switch (mode) {
                  RouteMode.fastest => Icons.timer_outlined,
                  RouteMode.accessible => Icons.accessible_rounded,
                  RouteMode.fewestTransfers => Icons.elevator_outlined,
                },
                color: NavColors.blue,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mode.label,
                      style: const TextStyle(
                        color: NavColors.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      mode.hint,
                      style: const TextStyle(
                        color: NavColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
