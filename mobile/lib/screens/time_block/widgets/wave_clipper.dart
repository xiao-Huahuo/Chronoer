import 'package:flutter/material.dart';

class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    
    // 恢复最初的浅波浪
    path.lineTo(0, size.height - 40); 
    
    var controlPoint = Offset(size.width / 2, size.height); 
    var endPoint = Offset(size.width, size.height - 40);
    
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