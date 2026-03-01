import 'package:flutter/material.dart';
import '../models/sys_config.dart';
import '../services/sys_config_service.dart';

class SysConfigProvider with ChangeNotifier {
  final SysConfigService _service = SysConfigService();
  
  SysConfig? _config;
  bool _isLoading = false;
  String? _error;

  SysConfig? get config => _config;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // 获取设置
  Future<void> fetchConfig() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _config = await _service.getSettings();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // 更新设置
  Future<void> updateConfig({
    String? theme,
    String? language,
    String? todoLayout,
    bool? todoShowCompleted,
  }) async {
    if (_config == null) return;

    // 乐观更新：先更新本地状态，让 UI 立即响应
    final oldConfig = _config;
    _config = _config!.copyWith(
      theme: theme,
      language: language,
      todoLayout: todoLayout,
      todoShowCompleted: todoShowCompleted,
    );
    notifyListeners();

    try {
      // 准备请求数据
      final Map<String, dynamic> data = {};
      if (theme != null) data['theme'] = theme;
      if (language != null) data['language'] = language;
      if (todoLayout != null) data['todo_layout'] = todoLayout;
      if (todoShowCompleted != null) data['todo_show_completed'] = todoShowCompleted;

      // 发送请求
      final newConfig = await _service.updateSettings(data);
      
      // 确保本地状态与服务器一致
      _config = newConfig;
      notifyListeners();
    } catch (e) {
      // 如果失败，回滚状态
      _config = oldConfig;
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }
}