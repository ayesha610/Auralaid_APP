import 'dart:ui';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/bionic_theme.dart';
import 'bluetooth_pairing.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = BionicTheme.adaptiveBackground(context);
    final titleColor = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;
    final subColor = BionicTheme.dimText(context);

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          // --- 1. BACKGROUND GLOWS (Spotlights) ---
          // Top Blue Glow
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
                    const Color(0xFF2D8CFF).withOpacity(isDark ? 0.15 : 0.10),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.7],
                ),
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                  begin: const Offset(1.0, 1.0),
                  end: const Offset(1.2, 1.2),
                  duration: 4.seconds,
                ),
          ),
          // Bottom Cyan Glow
          Positioned(
            bottom: -200,
            left: -100,
            right: -100,
            child: Container(
              height: 500,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF00D2D3).withOpacity(isDark ? 0.10 : 0.06),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.7],
                ),
              ),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                  begin: const Offset(1.2, 1.2),
                  end: const Offset(1.0, 1.0),
                  duration: 5.seconds,
                ),
          ),

          // --- 2. GRID PATTERN OVERLAY ---
          Positioned.fill(
            child: CustomPaint(
              painter: GridPatternPainter(isDark),
            ),
          ),

          // --- 3. MAIN CONTENT ---
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),

                    // LOGO CONTAINER WITH GLASS EFFECT
                    _buildGlassLogo()
                        .animate()
                        .scale(duration: 800.ms, curve: Curves.easeOutBack)
                        .fadeIn(),

                    const SizedBox(height: 40),

                    // TITLE
                    Text(
                      'Auralaid',
                      style: GoogleFonts.inter(
                        fontSize: 48,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                        letterSpacing: -1.5,
                        shadows: [
                          BoxShadow(
                            color: Colors.blue.withOpacity(0.5),
                            blurRadius: 20,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                    ).animate().fadeIn(delay: 200.ms).moveY(begin: 20, end: 0),

                    const SizedBox(height: 8),

                    // SUBTITLE
                    Text(
                      'Bionic Hearing Companion',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        color: subColor,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                      ),
                    ).animate().fadeIn(delay: 400.ms).moveY(begin: 10, end: 0),

                    const SizedBox(height: 8),

                    // POWERED BY BADGE
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Color(0xFF2D8CFF), Color(0xFF00D2D3)],
                      ).createShader(bounds),
                      child: Text(
                        'POWERED BY PI 4 INTELLIGENCE',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 2.0,
                        ),
                      ),
                    ).animate().fadeIn(delay: 600.ms),

                    const SizedBox(height: 60),

                    // FEATURE LIST
                    Column(
                      children: [
                        _buildFeatureCard(
                            LucideIcons.mic, "Real-time transcription", 0),
                        const SizedBox(height: 12),
                        _buildFeatureCard(
                            LucideIcons.activity, "Bio-health monitoring", 1),
                        const SizedBox(height: 12),
                        _buildFeatureCard(
                            LucideIcons.cpu, "AI-powered noise filtering", 2),
                      ],
                    ),

                    const SizedBox(height: 60),

                    // GLOWING CTA BUTTON
                    _buildGlowingButton(context)
                        .animate()
                        .fadeIn(delay: 1200.ms)
                        .moveY(begin: 20, end: 0),

                    const SizedBox(height: 40),

                    // VERSION FOOTER
                    Text(
                      'Version 3.0 • Medical Grade',
                      style: GoogleFonts.inter(
                        color: subColor.withOpacity(0.8),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                      ),
                    ).animate().fadeIn(delay: 1500.ms),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassLogo() {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF0B0F19).withOpacity(0.8),
            const Color(0xFF0B0F19).withOpacity(0.6),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2D8CFF).withOpacity(0.2),
            blurRadius: 30,
            spreadRadius: -5,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.05),
                  Colors.transparent,
                ],
              ),
            ),
            child: const Icon(LucideIcons.waves,
                size: 56, color: Color(0xFF2D8CFF)),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard(IconData icon, String text, int index) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          // Dot Indicator
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: const Color(0xFF00D2D3),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF00D2D3).withOpacity(0.5),
                  blurRadius: 8,
                )
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Text
          Text(
            text,
            style: GoogleFonts.inter(
              color: Theme.of(context).textTheme.bodyMedium?.color ??
                  const Color(0xFFE2E8F0),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(delay: (900 + (index * 100)).ms)
        .slideX(begin: -0.1, end: 0);
  }

  Widget _buildGlowingButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const BluetoothPairing()),
        );
      },
      child: Container(
        height: 56,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            colors: [Color(0xFF2D8CFF), Color(0xFF00C2FF)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2D8CFF).withOpacity(0.4),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Get Started',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(LucideIcons.arrowRight, color: Colors.white, size: 20),
          ],
        ),
      ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
            begin: const Offset(1.0, 1.0),
            end: const Offset(1.02, 1.02),
            duration: 2.seconds,
          ),
    );
  }
}

// Painter for the subtle grid background
class GridPatternPainter extends CustomPainter {
  GridPatternPainter(this.isDark);
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = (isDark ? Colors.white : const Color(0xFF0F172A))
          .withOpacity(isDark ? 0.03 : 0.05)
      ..strokeWidth = 1;

    const double spacing = 40.0;

    // Vertical lines
    for (double i = 0; i < size.width; i += spacing) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }

    // Horizontal lines
    for (double i = 0; i < size.height; i += spacing) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}