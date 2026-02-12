import 'package:flutter/material.dart';

class ArrowButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isEnabled;
  final bool isLoading;

  const ArrowButton({
    super.key,
    required this.onPressed,
    this.isEnabled = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isEnabled && !isLoading ? onPressed : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isEnabled ? const Color(0xFFD4FF80) : Colors.grey[400], // 亮黄 vs 灰
          border: isEnabled ? Border.all(color: Colors.white, width: 2) : null, // 白色边缘
          boxShadow: isEnabled
              ? [
                  BoxShadow(
                    color: const Color(0xFFD4FF80).withOpacity(0.5),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : const Icon(Icons.arrow_forward, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}