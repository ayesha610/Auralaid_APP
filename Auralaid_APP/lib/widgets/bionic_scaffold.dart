import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/bionic_theme.dart';

class BionicScaffold extends StatelessWidget {
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;

  const BionicScaffold({
    super.key, 
    required this.body, 
    this.appBar, 
    this.floatingActionButton
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = BionicTheme.adaptiveBackground(context);
    final gridColor = isDark
        ? Colors.white.withOpacity(0.02)
        : const Color(0xFF0F172A).withOpacity(0.04);

    return Scaffold(
      backgroundColor: bgColor,
      extendBodyBehindAppBar: true, // Allows content to flow behind header
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      body: Stack(
        children: [
          // --- 1. BACKGROUND SPOTLIGHTS ---
          Positioned(
            top: -200,
            left: -100,
            right: -100,
            child: Container(
              height: 600,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF2D8CFF).withOpacity(isDark ? 0.12 : 0.08),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.7],
                ),
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
              begin: const Offset(1.0, 1.0), end: const Offset(1.2, 1.2), duration: 6.seconds
            ),
          ),
          Positioned(
            bottom: -200,
            right: -100,
            child: Container(
              width: 500,
              height: 500,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF00D2D3).withOpacity(isDark ? 0.08 : 0.06),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.7],
                ),
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
              begin: const Offset(1.2, 1.2), end: const Offset(1.0, 1.0), duration: 7.seconds
            ),
          ),

          // --- 2. GRID OVERLAY ---
          Positioned.fill(
            child: CustomPaint(painter: _GridPainter(gridColor)),
          ),

          // --- 3. PAGE CONTENT ---
          SafeArea(child: body),
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final Color color;
  _GridPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..strokeWidth = 1;
    for (double i = 0; i < size.width; i += 40) canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    for (double i = 0; i < size.height; i += 40) canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}