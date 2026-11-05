import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';

/// Paint-only pulse: the row tree is static, with no timer or artificial delay.
class CatalogListSkeleton extends StatefulWidget {
  const CatalogListSkeleton({super.key, this.count = 4});
  final int count;
  @override
  State<CatalogListSkeleton> createState() => _CatalogListSkeletonState();
}

class _CatalogListSkeletonState extends State<CatalogListSkeleton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  late final _opacity = Tween<double>(
    begin: .50,
    end: 1,
  ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Đang tải danh sách',
    liveRegion: true,
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: FadeTransition(
          opacity: _opacity,
          child: Column(
            children: [
              for (var i = 0; i < widget.count; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      _bone(64, 64, radius: 10),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FractionallySizedBox(
                              widthFactor: .76,
                              child: _bone(double.infinity, 16),
                            ),
                            const SizedBox(height: 10),
                            FractionallySizedBox(
                              widthFactor: .52,
                              child: _bone(double.infinity, 12),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                    ],
                  ),
                ),
                if (i < widget.count - 1)
                  const Divider(
                    indent: 76,
                    height: 1,
                    color: WayFloTokens.bgSecondary,
                  ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
  Widget _bone(double width, double height, {double radius = 5}) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: WayFloTokens.surfaceBorder,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}
