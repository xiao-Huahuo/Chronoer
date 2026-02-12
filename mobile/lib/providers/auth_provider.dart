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

  // 登录逻辑
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      // 1. 调用登录接口获取 Token
      final token = await _authService.login(email, password);
      
      // 2. 保存 Token 到本地
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('access_token', token);
      
      // 3. 获取用户信息
      _user = await _authService.getMe();
      
      _setLoading(false);
      return true; // 登录成功
    } catch (e) {
      _errorMessage = e.toString();
      _setLoading(false);
      return false; // 登录失败
    }
  }

  // 登出
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    _user = null;
    notifyListeners();
  }

  // 检查本地是否有 Token (自动登录)
  Future<void> checkAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    
    if (token != null) {
      try {
        _user = await _authService.getMe();
        notifyListeners();
      } catch (e) {
        // Token 可能过期了
        await logout();
      }
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}