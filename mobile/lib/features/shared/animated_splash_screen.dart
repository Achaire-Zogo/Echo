import 'package:flutter/material.dart';

import '../../core/theme/declic_theme.dart';

class AnimatedSplashScreen extends StatefulWidget {
  const AnimatedSplashScreen({super.key, required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<AnimatedSplashScreen> createState() => _AnimatedSplashScreenState();
}

class _AnimatedSplashScreenState extends State<AnimatedSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;
  late final Animation<double> _waveWidth;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
    _scale = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, .62, curve: Curves.easeOutBack),
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, .42, curve: Curves.easeOut),
    );
    _waveWidth = CurvedAnimation(
      parent: _controller,
      curve: const Interval(.32, 1, curve: Curves.easeOutCubic),
    );
    _controller.forward();
    Future<void>.delayed(const Duration(milliseconds: 1450), () {
      if (mounted) {
        widget.onComplete();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DeclicPalette.deepWater,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FadeTransition(
                  opacity: _opacity,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: .72, end: 1).animate(_scale),
                    child: Container(
                      width: 108,
                      height: 108,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: DeclicPalette.wave.withValues(alpha: .22),
                            blurRadius: 34,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: Image.asset('assets/logo/declic_logo.png'),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                FadeTransition(
                  opacity: _opacity,
                  child: Text(
                    'Agenda scolaire',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.2,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: 132,
                  height: 3,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 132 * _waveWidth.value,
                      decoration: BoxDecoration(
                        color: DeclicPalette.gold,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
