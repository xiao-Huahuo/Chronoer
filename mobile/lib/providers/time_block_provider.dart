import 'package:flutter/material.dart';
import '../models/time_block.dart';
import '../services/time_block_service.dart';
import '../services/notification_service.dart';

class TimeBlockProvider with ChangeNotifier {
  final TimeBlockService _service = TimeBlockService();
  final NotificationService _notificationService = NotificationService();
  
  List<TimeBlock> _blocks = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<TimeBlock> get blocks => _blocks;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // 获取列表
  Future<void> fetchBlocks({DateTime? date}) async {
    _setLoading(true);
    try {
      // 默认查询当天的 (或者你可以改成查询最近一个月的)
      // 这里暂时不传参，查询所有，后端默认排序
      _blocks = await _service.getBlocks();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // 添加
  Future<bool> addBlock(TimeBlock block) async {
    try {
      final newBlock = await _service.createBlock(block);
      _blocks.insert(0, newBlock); // 插到最前面
      
      // 调度通知
      if (newBlock.hasAlarm && newBlock.timeFrom != null && newBlock.id != null) {
        await _notificationService.scheduleNotification(
          id: newBlock.id!,
          title: "待办提醒",
          body: newBlock.title,
          scheduledTime: newBlock.timeFrom!,
        );
      }
      
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // 更新
  Future<bool> editBlock(int id, Map<String, dynamic> updates) async {
    try {
      final updatedBlock = await _service.updateBlock(id, updates);
      final index = _blocks.indexWhere((b) => b.id == id);
      if (index != -1) {
        _blocks[index] = updatedBlock;
        
        // 更新通知逻辑
        // 1. 先取消旧的通知 (无论是否开启，先取消总是安全的)
        await _notificationService.cancelNotification(id);
        
        // 2. 如果开启了闹钟且有开始时间，且未完成/未废弃，则重新调度
        if (updatedBlock.hasAlarm && 
            updatedBlock.timeFrom != null && 
            updatedBlock.status != TimeStatus.completed &&
            updatedBlock.status != TimeStatus.deserted) {
          
          await _notificationService.scheduleNotification(
            id: updatedBlock.id!,
            title: "待办提醒",
            body: updatedBlock.title,
            scheduledTime: updatedBlock.timeFrom!,
          );
        }
        
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  // 删除
  Future<bool> removeBlock(int id) async {
    try {
      await _service.deleteBlock(id);
      _blocks.removeWhere((b) => b.id == id);
      
      // 取消通知
      await _notificationService.cancelNotification(id);
      
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}