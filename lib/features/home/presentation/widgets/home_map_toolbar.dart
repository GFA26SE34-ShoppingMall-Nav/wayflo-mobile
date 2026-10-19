import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

/// Flat map chrome; callbacks stay owned by HomePage, not by the visual layer.
class HomeMapToolbar extends StatelessWidget {
  const HomeMapToolbar({
    super.key,
    required this.onSearch,
    required this.onVoice,
    required this.onScan,
    required this.onBuildings,
    required this.onNearby,
    required this.onEvents,
    required this.onRecommendations,
  });

  final VoidCallback onSearch, onVoice, onScan;
  final VoidCallback onBuildings, onNearby, onEvents, onRecommendations;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: SafeArea(
      bottom: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            decoration: BoxDecoration(
              border: Border.all(color: WfDashColors.cardBorder),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: onSearch,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 16, 0, 16),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search_rounded,
                            color: WfDashColors.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Tìm tòa nhà, địa điểm',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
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
                IconButton(
                  tooltip: 'Tìm kiếm bằng giọng nói',
                  onPressed: onVoice,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(
                    Icons.mic_none_rounded,
                    color: WfDashColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(
                  height: 24,
                  child: VerticalDivider(
                    width: 1,
                    color: WfDashColors.cardBorder,
                  ),
                ),
                IconButton(
                  tooltip: 'Quét mã',
                  onPressed: onScan,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(
                    Icons.qr_code_scanner_rounded,
                    color: WfDashColors.primary,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked =
                  constraints.maxWidth < 350 ||
                  MediaQuery.textScalerOf(context).scale(12) > 16;
              return DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: WfDashColors.cardBorder),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Shortcut(
                        'Tòa nhà 3D',
                        Icons.apartment_rounded,
                        onBuildings,
                        selected: true,
                        stacked: stacked,
                      ),
                      _Shortcut(
                        'Gần tôi',
                        Icons.near_me_outlined,
                        onNearby,
                        stacked: stacked,
                      ),
                      _Shortcut(
                        'Sự kiện',
                        Icons.event_outlined,
                        onEvents,
                        stacked: stacked,
                      ),
                      _Shortcut(
                        'Gợi ý',
                        Icons.auto_awesome_outlined,
                        onRecommendations,
                        stacked: stacked,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    ),
  );
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(
    this.label,
    this.icon,
    this.onTap, {
    required this.stacked,
    this.selected = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool stacked, selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? WfDashColors.primary : WfDashColors.textSecondary;
    final glyph = Icon(icon, size: 18, color: color);
    final text = Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: color),
    );
    return Expanded(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: stacked ? 68 : 48),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  width: 2,
                  color: selected ? WfDashColors.primary : Colors.transparent,
                ),
              ),
            ),
            child: stacked
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [glyph, const SizedBox(height: 4), text],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      glyph,
                      const SizedBox(width: 4),
                      Flexible(child: text),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
