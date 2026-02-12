import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LogoWidget extends StatefulWidget {
  final double fontSize;
  final bool enableAnimation;

  const LogoWidget({
    super.key,
    this.fontSize = 64,
    this.enableAnimation = false,
  });

  @override
  State<LogoWidget> createState() => _LogoWidgetState();
}

class _LogoWidgetState extends State<LogoWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final String _text = "Chronoer";

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    if (widget.enableAnimation) {
      // 延迟一点点播放，确保 Widget 已经挂载，且避开 Hero 的初始化干扰
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) _controller.forward();
      });
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 构建内部的文字 Row
    Widget textRow = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(_text.length, (index) {
          final start = index * 0.1;
          final end = start + 0.4;
          
          final animation = CurvedAnimation(
            parent: _controller,
            curve: Interval(
              start.clamp(0.0, 1.0),
              end.clamp(0.0, 1.0),
              curve: Curves.easeOutBack,
            ),
          );

          return AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, 50 * (1 - animation.value)),
                child: Opacity(
                  opacity: animation.value.clamp(0.0, 1.0),
                  child: child,
                ),
              );
            },
            child: Text(
              _text[index],
              style: GoogleFonts.poppins(
                fontSize: widget.fontSize,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 2.0,
              ),
            ),
          );
        }),
      ),
    );

    // 如果启用了入场动画，暂时移除 Hero，避免冲突（或者保留 Hero 但要注意 tag）
    // 这里为了保证入场动画效果，我们在 enableAnimation=true 时不使用 Hero
    // 等动画播放完再包上 Hero？太复杂了。
    // 实际上，只要 tag 一致，Hero 应该能处理。
    // 让我们试试保留 Hero。
    
    return Hero(
      tag: 'app_logo',
      child: Material(
        color: Colors.transparent,
        child: textRow,
      ),
    );
  }
}