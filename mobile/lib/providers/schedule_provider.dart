import 'package:flutter/material.dart';
import '../models/schedule.dart';
import '../services/schedule_service.dart';

class ScheduleProvider with ChangeNotifier {
  final ScheduleService _service = ScheduleService();
  
  List<Schedule> _schedules = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Schedule> get schedules => _schedules;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchSchedules() async {
    _setLoading(true);
    try {
      _schedules = await _service.getSchedules();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateSchedule(int sid, Map<String, dynamic> updates) async {
    try {
      final updatedSchedule = await _service.updateSchedule(sid, updates);
      final index = _schedules.indexWhere((s) => s.sid == sid);
      if (index != -1) {
        // 更新列表中的数据，但保留原来的 rules (因为 update 接口可能不返回 rules，或者我们不想全量刷新)
        // 这里假设后端返回了完整的 Schedule 对象
        _schedules[index] = updatedSchedule;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteSchedule(int sid) async {
    try {
      await _service.deleteSchedule(sid);
      _schedules.removeWhere((s) => s.sid == sid);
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