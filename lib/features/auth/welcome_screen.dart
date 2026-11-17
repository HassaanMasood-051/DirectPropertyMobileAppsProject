import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. House photo filling the whole screen
          Image.asset(
            'assets/images/house.png',
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
          ),

          // 2. Dark overlay so the text is easy to read
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xCC0B0607),
                  Color(0x330B0607),
                  Color(0xB30B0607),
                  Color(0xF20B0607),
                ],
                stops: [0.0, 0.35, 0.7, 1.0],
              ),
            ),
          ),

          // 3. Red glow curves in the corners
          const CustomPaint(painter: _GlowCurvesPainter()),

          // 4. Text and buttons
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  const Text.rich(
                    TextSpan(children: [
                      TextSpan(text: 'Your '),
                      TextSpan(
                          text: 'Dream',
                          style: TextStyle(color: AppColors.red)),
                      TextSpan(text: '\nProperty Awaits'),
                    ]),
                    style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        height: 1.15),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Discover the best properties\nin your area, effortlessly.',
                    style: TextStyle(
                        color: AppColors.textMuted, fontSize: 16, height: 1.4),
                  ),
                  const SizedBox(height: 28),
                  Row(children: [_dot(true), _dot(false), _dot(false)]),
                  const SizedBox(height: 28),

                  // Gradient red button with arrow
                  GestureDetector(
                    onTap: () => context.go('/signup'),
                    child: Container(
                      height: 56,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF2A2A), Color(0xFF8E1013)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.red.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Get Started',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          SizedBox(width: 10),
                          Icon(Icons.arrow_forward, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('Sign In'),
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(bool active) => Container(
        width: 8,
        height: 8,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? AppColors.red : Colors.white24,
        ),
      );
}

/// Draws the glowing red curves in the top-left and bottom-right corners.
class _GlowCurvesPainter extends CustomPainter {
  const _GlowCurvesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Top-left curve
    final top = Path()
      ..moveTo(0, h * 0.16)
      ..cubicTo(w * 0.22, h * 0.14, w * 0.3, h * 0.04, w * 0.5, 0);

    // Bottom-right curve
    final bottom = Path()
      ..moveTo(w, h * 0.86)
      ..cubicTo(w * 0.8, h * 0.9, w * 0.7, h * 0.97, w * 0.5, h);

    final glow = Paint()
      ..color = AppColors.red.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final line = Paint()
      ..color = const Color(0xFFFF4D4D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    for (final p in [top, bottom]) {
      canvas.drawPath(p, glow);
      canvas.drawPath(p, line);
    }

    // Soft red fill in the corners
    final topFill = Path.from(top)
      ..lineTo(0, 0)
      ..close();
    final bottomFill = Path.from(bottom)
      ..lineTo(w, h)
      ..close();
    final fill = Paint()..color = AppColors.redDark.withValues(alpha: 0.35);
    canvas.drawPath(topFill, fill);
    canvas.drawPath(bottomFill, fill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}