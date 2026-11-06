import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';

const _mapPillRadius = BorderRadius.all(Radius.circular(999));

/// Calm, progressive map chrome. Business callbacks remain owned by HomePage.
enum HomeMapQuickAction { nearby, events, offers }

class HomeMapToolbar extends StatefulWidget {
  const HomeMapToolbar({
    super.key,
    required this.onSearch,
    required this.onVoice,
    required this.onNearby,
    required this.onEvents,
    required this.onOffers,
    this.initialAction = HomeMapQuickAction.nearby,
  });

  final VoidCallback onSearch, onVoice;
  final VoidCallback onNearby, onEvents, onOffers;
  final HomeMapQuickAction initialAction;

  @override
  State<HomeMapToolbar> createState() => _HomeMapToolbarState();
}

class _HomeMapToolbarState extends State<HomeMapToolbar> {
  late HomeMapQuickAction _selectedAction;

  @override
  void initState() {
    super.initState();
    _selectedAction = widget.initialAction;
  }

  void _select(HomeMapQuickAction action, VoidCallback callback) {
    if (_selectedAction != action) setState(() => _selectedAction = action);
    callback();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: WayFloTokens.transparent,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: _MapToolbarSurface(
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: _mapPillRadius,
                        onTap: widget.onSearch,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 56),
                          padding: const EdgeInsets.only(left: 16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                color: colors.primary,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Tìm tòa nhà, cửa hàng…',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: WayFloTypography.body.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tìm kiếm bằng giọng nói',
                      onPressed: widget.onVoice,
                      constraints: const BoxConstraints.tightFor(
                        width: 48,
                        height: 56,
                      ),
                      icon: Icon(
                        Icons.mic_none_rounded,
                        color: colors.onSurfaceVariant,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SingleChildScrollView(
              key: const ValueKey('home-map-quick-actions'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  _MapQuickAction(
                    icon: Icons.near_me_outlined,
                    label: 'Gần tôi',
                    selected: _selectedAction == HomeMapQuickAction.nearby,
                    onTap: () =>
                        _select(HomeMapQuickAction.nearby, widget.onNearby),
                  ),
                  const SizedBox(width: 8),
                  _MapQuickAction(
                    icon: Icons.event_outlined,
                    label: 'Sự kiện',
                    selected: _selectedAction == HomeMapQuickAction.events,
                    onTap: () =>
                        _select(HomeMapQuickAction.events, widget.onEvents),
                  ),
                  const SizedBox(width: 8),
                  _MapQuickAction(
                    icon: Icons.sell_outlined,
                    label: 'Ưu đãi',
                    selected: _selectedAction == HomeMapQuickAction.offers,
                    onTap: () =>
                        _select(HomeMapQuickAction.offers, widget.onOffers),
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

class _MapQuickAction extends StatelessWidget {
  const _MapQuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.selected,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: LiquidGlassSurface(
        borderRadius: _mapPillRadius,
        blurSigma: 16,
        shadow: false,
        tint: selected ? WayFloTokens.selectedFill : null,
        child: Material(
          key: ValueKey('home-map-action-$label'),
          color: selected
              ? colors.primary.withValues(alpha: .07)
              : WayFloTokens.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: WayFloTokens.minimumTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 18, color: colors.primary),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WayFloTypography.caption.copyWith(
                        color: selected ? colors.primary : colors.onSurface,
                        fontWeight: WayFloTypography.semibold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapToolbarSurface extends StatelessWidget {
  const _MapToolbarSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      borderRadius: _mapPillRadius,
      blurSigma: 22,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: child,
      ),
    );
  }
}
