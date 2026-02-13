import 'package:flutter/material.dart';

class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    
    // 起点抬高
    path.lineTo(0, size.height - 80); 
    
    // 控制点抬高
    var controlPoint = Offset(size.width / 2, size.height - 20); 
    // 终点抬高
    var endPoint = Offset(size.width, size.height - 80);
    
    path.quadraticBezierTo(
      controlPoint.dx,
      controlPoint.dy,
      endPoint.dx,
      endPoint.dy,
    );
    
    path.lineTo(size.width, 0);
    path.close();
    
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) {
    return true; 
  }
}