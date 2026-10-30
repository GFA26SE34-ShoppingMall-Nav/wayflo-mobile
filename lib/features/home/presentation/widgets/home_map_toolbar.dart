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
                      onTap: onSearch,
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
                      onPressed: onScan,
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
        ],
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
