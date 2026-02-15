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
            Color(0xFFE0F7FA), // 极浅青蓝 (Cyan 50) - 增加亮度对比
            Color(0xFF87CEFA), // 浅蓝色 (LightSkyBlue)
            Color(0xFF5858BC), // 晶蓝色 (Crystal Blue)
            Color(0xFF002059), // 深蓝 (Deep Blue) - 增加深度对比
          ],
          stops: [0.0, 0.3, 0.7, 1.0], // 非均匀分布，增强层次感
        ),
      ),
      child: SafeArea(child: child),
    );
  }
}