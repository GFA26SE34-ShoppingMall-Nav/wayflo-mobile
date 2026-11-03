import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';

/// Calm, progressive map chrome. Business callbacks remain owned by HomePage.
enum HomeMapQuickAction { nearby, events, recommendations }

class HomeMapToolbar extends StatefulWidget {
  const HomeMapToolbar({
    super.key,
    required this.onSearch,
    required this.onVoice,
    required this.onScan,
    required this.onNearby,
    required this.onEvents,
    required this.onRecommendations,
    this.initialAction = HomeMapQuickAction.nearby,
  });

  final VoidCallback onSearch, onVoice, onScan;
  final VoidCallback onNearby, onEvents, onRecommendations;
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
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
              child: _MapToolbarSurface(
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(34),
                        onTap: widget.onSearch,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 18),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                color: colors.primary,
                                size: 29,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  'Tìm tòa nhà, cửa hàng…',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        color: colors.onSurfaceVariant
                                            .withValues(alpha: .82),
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
                        height: 64,
                      ),
                      icon: Icon(
                        Icons.mic_none_rounded,
                        color: colors.onSurfaceVariant,
                        size: 25,
                      ),
                    ),
                    SizedBox(
                      height: 30,
                      child: VerticalDivider(
                        width: 1,
                        thickness: .5,
                        color: colors.outlineVariant,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Quét mã QR',
                      onPressed: widget.onScan,
                      constraints: const BoxConstraints.tightFor(
                        width: 54,
                        height: 64,
                      ),
                      icon: Icon(
                        Icons.qr_code_scanner_rounded,
                        color: colors.primary,
                        size: 27,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SingleChildScrollView(
              key: const ValueKey('home-map-quick-actions'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(18, 7, 18, 10),
              child: Row(
                children: [
                  _MapQuickAction(
                    icon: Icons.near_me_outlined,
                    label: 'Gần tôi',
                    selected: _selectedAction == HomeMapQuickAction.nearby,
                    onTap: () =>
                        _select(HomeMapQuickAction.nearby, widget.onNearby),
                  ),
                  const SizedBox(width: 10),
                  _MapQuickAction(
                    icon: Icons.event_outlined,
                    label: 'Sự kiện',
                    selected: _selectedAction == HomeMapQuickAction.events,
                    onTap: () =>
                        _select(HomeMapQuickAction.events, widget.onEvents),
                  ),
                  const SizedBox(width: 10),
                  _MapQuickAction(
                    icon: Icons.auto_awesome_outlined,
                    label: 'Dành cho bạn',
                    selected:
                        _selectedAction == HomeMapQuickAction.recommendations,
                    onTap: () => _select(
                      HomeMapQuickAction.recommendations,
                      widget.onRecommendations,
                    ),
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
        borderRadius: BorderRadius.circular(25),
        blurSigma: 16,
        shadow: false,
        tint: selected ? const Color(0xFFDCEEFF) : null,
        child: Material(
          key: ValueKey('home-map-action-$label'),
          color: selected
              ? colors.primary.withValues(alpha: .07)
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 20, color: colors.primary),
                    const SizedBox(width: 7),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: selected ? colors.primary : colors.onSurface,
                        fontWeight: FontWeight.w600,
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
      borderRadius: BorderRadius.circular(32),
      blurSigma: 22,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: child,
      ),
    );
  }
}
