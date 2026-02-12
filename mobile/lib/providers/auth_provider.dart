import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  
  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  // 登录
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final token = await _authService.login(email, password);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('access_token', token);
      
      _user = await _authService.getMe();
      
      _setLoading(false);
      return true;
    } catch (e) {
      _handleError(e);
      _setLoading(false);
      return false;
    }
  }

  // 注册
  Future<bool> register(String uname, String email, String password, String? phone) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      // 1. 注册
      await _authService.register(uname, email, password, phone);
      
      // 2. 注册成功后自动登录
      return await login(email, password);
    } catch (e) {
      _handleError(e);
      _setLoading(false);
      return false;
    }
  }

  // 登出
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    _user = null;
    notifyListeners();
  }

  // 检查本地 Token
  Future<void> checkAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    
    if (token != null) {
      try {
        _user = await _authService.getMe();
        notifyListeners();
      } catch (e) {
        await logout();
      }
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  // 统一错误处理
  void _handleError(Object e) {
    if (e is DioException) {
      if (e.response != null && e.response!.data != null) {
        // 尝试从后端返回的 JSON 中提取 detail
        final data = e.response!.data;
        if (data is Map && data.containsKey('detail')) {
          _errorMessage = data['detail'].toString();
        } else {
          _errorMessage = "服务器错误: ${e.response!.statusCode}";
        }
      } else {
        _errorMessage = "网络连接失败，请检查网络";
      }
    } else {
      _errorMessage = e.toString();
    }
    notifyListeners();
  }
}