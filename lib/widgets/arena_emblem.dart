import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Animated 84x112 mini-arena emblem shown on the Home screen.
class ArenaEmblem extends StatefulWidget {
  const ArenaEmblem({super.key});

  @override
  State<ArenaEmblem> createState() => _ArenaEmblemState();
}

class _ArenaEmblemState extends State<ArenaEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _ballOffset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _ballOffset = Tween<Offset>(
      begin: const Offset(0, -12),
      end: const Offset(16, 12),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 86,
      height: 114,
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0x99FF3B5C),
            Color(0xFF252D45),
            Color(0x992E9BFF),
          ],
          stops: [0.0, 0.46, 1.0],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88000000),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0F1422),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(
          children: [
            // Center dashed net
            Positioned(
              top: 55,
              left: 12,
              right: 12,
              height: 1,
              child: CustomPaint(
                painter: const DashedLinePainter(
                  color: Color(0xFF3B4664),
                  dashWidth: 4,
                  dashSpace: 3,
                ),
              ),
            ),
            // Top red paddle
            Positioned(
              top: 16,
              left: 20,
              child: Container(
                width: 44,
                height: 6,
                decoration: BoxDecoration(
                  color: AppColors.red,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [
                    BoxShadow(color: Color(0xBFFF3B5C), blurRadius: 13),
                  ],
                ),
              ),
            ),
            // Bottom blue paddle
            Positioned(
              bottom: 16,
              left: 20,
              child: Container(
                width: 44,
                height: 6,
                decoration: BoxDecoration(
                  color: AppColors.blue,
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: const [
                    BoxShadow(color: Color(0xBF2E9BFF), blurRadius: 13),
                  ],
                ),
              ),
            ),
            // Static subtle trail dots
            const _TrailDot(top: 68, left: 27, opacity: 0.7),
            const _TrailDot(top: 74, left: 22, opacity: 0.45),
            const _TrailDot(top: 79, left: 18, opacity: 0.2),
            // Animated glowing ball
            AnimatedBuilder(
              animation: _ballOffset,
              builder: (context, child) {
                return Positioned(
                  top: 49 + _ballOffset.value.dy,
                  left: 28 + _ballOffset.value.dx,
                  child: child!,
                );
              },
              child: Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.red,
                      offset: Offset(-4, 0),
                      blurRadius: 12,
                    ),
                    BoxShadow(
                      color: AppColors.blue,
                      offset: Offset(4, 0),
                      blurRadius: 12,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrailDot extends StatelessWidget {
  final double top;
  final double left;
  final double opacity;

  const _TrailDot({
    required this.top,
    required this.left,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      child: Container(
        width: 3,
        height: 3,
        decoration: BoxDecoration(
          color: const Color(0xFFC5D0E9).withValues(alpha: opacity),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
