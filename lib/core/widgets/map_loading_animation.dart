import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';

/// Decorative loading only: never actual map data or a percentage complete.
class MapLoadingAnimation extends StatefulWidget {
  const MapLoadingAnimation({
    super.key,
    required this.title,
    required this.message,
  });
  final String title, message;
  @override
  State<MapLoadingAnimation> createState() => _MapLoadingAnimationState();
}

class _MapLoadingAnimationState extends State<MapLoadingAnimation>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  bool _foreground = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
  }

  void _syncMotion() {
    final enabled =
        _foreground &&
        TickerMode.of(context) &&
        !MediaQuery.disableAnimationsOf(context);
    if (enabled && !_motion.isAnimating) {
      _motion.repeat(reverse: true);
    } else if (!enabled && _motion.isAnimating) {
      _motion.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (mounted) _syncMotion();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: '${widget.title}. ${widget.message}',
    child: ExcludeSemantics(
      child: ColoredBox(
        color: WayFloTokens.bgTint,
        child: AnimatedBuilder(
          animation: _motion,
          builder: (context, _) {
            final color = Color.lerp(
              WayFloTokens.selectedFill,
              WayFloTokens.bgSecondary,
              _motion.value,
            )!;
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    key: const ValueKey('map-loading-skeleton-map'),
                    painter: _MapGhostPainter(color),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  top: 16,
                  child: _RouteFieldsSkeleton(color: color),
                ),
                Positioned(
                  right: 18,
                  bottom: 192,
                  child: Column(
                    children: [
                      _SkeletonCircle(color: color),
                      const SizedBox(height: 12),
                      _SkeletonCircle(color: color),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      20,
                      20,
                      20,
                      16 + MediaQuery.paddingOf(context).bottom,
                    ),
                    decoration: const BoxDecoration(
                      color: WayFloTokens.bgPrimary,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                    ),
                    child: _RouteSkeleton(color: color),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _RouteFieldsSkeleton extends StatelessWidget {
  const _RouteFieldsSkeleton({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('map-route-fields-skeleton'),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: WayFloTokens.bgPrimary,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: WayFloTokens.shadowSubtle,
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      children: [
        _row(.56),
        const SizedBox(height: 14),
        Divider(height: 1, color: color),
        const SizedBox(height: 14),
        _row(.72),
      ],
    ),
  );

  Widget _row(double factor) => Row(
    children: [
      _SkeletonCircle(color: color, size: 18),
      const SizedBox(width: 12),
      Expanded(
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: factor,
          child: _skeletonBar(color, double.infinity, 16),
        ),
      ),
    ],
  );
}

class _SkeletonCircle extends StatelessWidget {
  const _SkeletonCircle({required this.color, this.size = 48});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _RouteSkeleton extends StatelessWidget {
  const _RouteSkeleton({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('map-route-skeleton'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          _bar(40, 40, radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(
                  widthFactor: .7,
                  child: _bar(double.infinity, 14),
                ),
                const SizedBox(height: 8),
                FractionallySizedBox(
                  widthFactor: .45,
                  child: _bar(double.infinity, 10),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      _bar(double.infinity, 48, radius: 14),
    ],
  );
  Widget _bar(double width, double height, {double radius = 5}) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

class _MapGhostPainter extends CustomPainter {
  const _MapGhostPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    final roads = Path()
      ..moveTo(-20, size.height * .2)
      ..lineTo(size.width * .2, size.height * .3)
      ..lineTo(size.width * .1, size.height * .52)
      ..moveTo(size.width * .84, -20)
      ..lineTo(size.width * .7, size.height * .18)
      ..lineTo(size.width + 20, size.height * .27);
    canvas.drawPath(roads, paint);
  }

  @override
  bool shouldRepaint(_MapGhostPainter oldDelegate) =>
      oldDelegate.color != color;
}

Widget _skeletonBar(
  Color color,
  double width,
  double height, {
  double radius = 6,
}) => Container(
  width: width,
  height: height,
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
  ),
);
