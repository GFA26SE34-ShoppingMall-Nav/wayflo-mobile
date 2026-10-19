import 'dart:math' as math;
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
    duration: const Duration(milliseconds: 3600),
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
      _motion.repeat();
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
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFF7F9FC),
    child: LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < 400;
        return Stack(
          children: [
            const Positioned.fill(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _MapGhostPainter()),
                ),
              ),
            ),
            Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 24,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ExcludeSemantics(
                            child: RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: _motion,
                                builder: (context, _) => CustomPaint(
                                  key: const ValueKey('map-loading-orbit'),
                                  size: Size.square(compact ? 88 : 132),
                                  painter: _MapOrbitPainter(_motion.value),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: compact ? 16 : 24),
                          Semantics(
                            liveRegion: true,
                            label: '${widget.title}. ${widget.message}',
                            child: ExcludeSemantics(
                              child: Column(
                                children: [
                                  Text(
                                    widget.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontFamily: 'Geist',
                                      fontSize: 18,
                                      height: 1.35,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF14213D),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    widget.message,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontFamily: 'Geist',
                                      fontSize: 14,
                                      height: 1.5,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!compact)
                  ExcludeSemantics(
                    child: RepaintBoundary(
                      child: Container(
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                        ),
                        child: SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                            child: AnimatedBuilder(
                              animation: _motion,
                              builder: (context, child) => Opacity(
                                opacity:
                                    .65 +
                                    .25 *
                                        (1 -
                                            math.cos(
                                              _motion.value * math.pi * 2,
                                            )) /
                                        2,
                                child: child,
                              ),
                              child: const _RouteSkeleton(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

class _RouteSkeleton extends StatelessWidget {
  const _RouteSkeleton();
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
      _bar(double.infinity, 44, radius: 12),
    ],
  );
  Widget _bar(double width, double height, {double radius = 5}) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFE3EAF3),
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// Vector artwork, with no image decoding, blur or shader mask.
class _MapOrbitPainter extends CustomPainter {
  const _MapOrbitPainter(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final unit = size.width;
    final radius = unit * .43;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius, stroke..color = const Color(0xFFE2EAF6));
    final angle = progress * math.pi * 2 - math.pi / 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      angle - .8,
      .8,
      false,
      stroke
        ..color = const Color(0xFFB5CFFF)
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      center + Offset(math.cos(angle), math.sin(angle)) * radius,
      unit * .035,
      Paint()..color = const Color(0xFF1460FF),
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(math.sin(progress * math.pi * 2) * .09);
    canvas.scale(unit / 100);
    final panels = [
      Path()
        ..moveTo(-27, -18)
        ..lineTo(-9, -24)
        ..lineTo(-9, 20)
        ..lineTo(-27, 26)
        ..close(),
      Path()
        ..moveTo(-9, -24)
        ..lineTo(9, -18)
        ..lineTo(9, 26)
        ..lineTo(-9, 20)
        ..close(),
      Path()
        ..moveTo(9, -18)
        ..lineTo(27, -24)
        ..lineTo(27, 20)
        ..lineTo(9, 26)
        ..close(),
    ];
    const fills = [Color(0xFFE0ECFF), Color(0xFFF3F7FF), Color(0xFFD2E4FF)];
    for (var i = 0; i < panels.length; i++) {
      canvas.drawPath(panels[i], Paint()..color = fills[i]);
      canvas.drawPath(
        panels[i],
        Paint()
          ..color = const Color(0xFF8EB6F4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeJoin = StrokeJoin.round,
      );
    }
    final road = Path()
      ..moveTo(-23, 12)
      ..lineTo(-13, 7)
      ..lineTo(0, 11)
      ..lineTo(18, -1);
    canvas.drawPath(
      road,
      Paint()
        ..color = const Color(0xFF1460FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(
      const Offset(18, -1),
      3,
      Paint()..color = const Color(0xFF1460FF),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MapOrbitPainter oldDelegate) =>
      progress != oldDelegate.progress;
}

class _MapGhostPainter extends CustomPainter {
  const _MapGhostPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFEBF0F6)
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
  bool shouldRepaint(_MapGhostPainter oldDelegate) => false;
}
