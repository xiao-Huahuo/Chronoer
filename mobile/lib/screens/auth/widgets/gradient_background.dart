import 'package:flutter/material.dart';

class GradientBackground extends StatelessWidget {
  final Widget child;

  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFD4FF80), // 浅青黄
            Color(0xFF00E2DC), // 青色
            Color(0xFF002059), // 深蓝
          ],
          stops: [0.0, 0.5, 1.0], // 均匀分布
        ),
      ),
      child: SafeArea(child: child),
    );
  }
}