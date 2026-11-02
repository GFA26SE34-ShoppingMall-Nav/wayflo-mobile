import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

/// Flat map chrome; callbacks stay owned by HomePage, not by the visual layer.
class HomeMapToolbar extends StatefulWidget {
  const HomeMapToolbar({
    super.key,
    required this.onSearch,
    required this.onVoice,
    required this.onScan,
    required this.onNearby,
    required this.onEvents,
    required this.onRecommendations,
  });

  final VoidCallback onSearch, onVoice, onScan;
  final VoidCallback onNearby, onEvents, onRecommendations;

  @override
  State<HomeMapToolbar> createState() => _HomeMapToolbarState();
}

enum _MapQuickActionKind { nearby, events, recommendations }

class _HomeMapToolbarState extends State<HomeMapToolbar> {
  _MapQuickActionKind _selectedAction = _MapQuickActionKind.nearby;

  void _select(_MapQuickActionKind action, VoidCallback callback) {
    setState(() => _selectedAction = action);
    callback();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: SafeArea(
      bottom: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: _MapToolbarSurface(
                    child: InkWell(
                      onTap: widget.onSearch,
                      borderRadius: BorderRadius.circular(18),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Icon(
                              Icons.search_rounded,
                              color: WfDashColors.primary,
                              size: 25,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Tìm trung tâm, cửa hàng…',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: WfDashColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 56,
                  child: _MapToolbarSurface(
                    child: IconButton(
                      tooltip: 'Quét mã',
                      onPressed: widget.onScan,
                      icon: const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: WfDashColors.primary,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            key: const ValueKey('home-map-quick-actions'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Row(
              children: [
                _MapQuickAction(
                  icon: Icons.near_me_rounded,
                  label: 'Gần tôi',
                  selected: _selectedAction == _MapQuickActionKind.nearby,
                  onTap: () =>
                      _select(_MapQuickActionKind.nearby, widget.onNearby),
                ),
                const SizedBox(width: 8),
                _MapQuickAction(
                  icon: Icons.event_outlined,
                  label: 'Sự kiện',
                  selected: _selectedAction == _MapQuickActionKind.events,
                  onTap: () =>
                      _select(_MapQuickActionKind.events, widget.onEvents),
                ),
                const SizedBox(width: 8),
                _MapQuickAction(
                  icon: Icons.auto_awesome_rounded,
                  label: 'Dành cho bạn',
                  selected:
                      _selectedAction == _MapQuickActionKind.recommendations,
                  onTap: () => _select(
                    _MapQuickActionKind.recommendations,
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

class _MapQuickAction extends StatelessWidget {
  const _MapQuickAction({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 104, minHeight: 48),
      child: Material(
        key: ValueKey('home-map-action-$label'),
        color: selected ? WfDashColors.primary : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: WayFloTokens.radiusButton,
          side: BorderSide(
            color: selected ? WfDashColors.primary : WayFloTokens.borderSubtle,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 19,
                  color: selected ? Colors.white : WfDashColors.primary,
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? Colors.white : WfDashColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _MapToolbarSurface extends StatelessWidget {
  const _MapToolbarSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    height: 56,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0x14000000)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1A102A56),
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}
