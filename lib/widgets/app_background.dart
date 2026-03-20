import 'package:flutter/material.dart';

class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.surface.withOpacity(0.8),
                scheme.background.withOpacity(0.95),
              ],
            ),
          ),
        ),
        Positioned(
          top: -120,
          right: -80,
          child: _BlurBall(
            color: scheme.secondary.withOpacity(0.25),
            size: 220,
          ),
        ),
        Positioned(
          bottom: -140,
          left: -90,
          child: _BlurBall(color: scheme.tertiary.withOpacity(0.18), size: 240),
        ),
        child,
      ],
    );
  }
}

class _BlurBall extends StatelessWidget {
  const _BlurBall({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [BoxShadow(blurRadius: 80, color: color, spreadRadius: 10)],
      ),
    );
  }
}
