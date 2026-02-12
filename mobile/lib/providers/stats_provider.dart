import 'package:flutter/material.dart';
import '../models/stats.dart';
import '../services/stats_service.dart';

class StatsProvider with ChangeNotifier {
  final StatsService _service = StatsService();

  DailyTimeDistributionStats? _dailyStats;
  WorkingDurationStats? _workTrendStats;
  PlanTodayProcessionStats? _todayProgressStats;

  bool _isLoadingDaily = false;
  bool _isLoadingTrend = false;
  bool _isLoadingProgress = false;

  DailyTimeDistributionStats? get dailyStats => _dailyStats;
  WorkingDurationStats? get workTrendStats => _workTrendStats;
  PlanTodayProcessionStats? get todayProgressStats => _todayProgressStats;

  bool get isLoadingDaily => _isLoadingDaily;
  bool get isLoadingTrend => _isLoadingTrend;
  bool get isLoadingProgress => _isLoadingProgress;

  // 获取一日分布
  Future<void> fetchDailyStats({DateTime? date}) async {
    _isLoadingDaily = true;
    notifyListeners();
    try {
      _dailyStats = await _service.getDailyDistribution(date: date);
    } catch (e) {
      print("Error fetching daily stats: $e");
    } finally {
      _isLoadingDaily = false;
      notifyListeners();
    }
  }

  // 获取工作趋势
  Future<void> fetchWorkTrendStats({String rangeType = 'week'}) async {
    _isLoadingTrend = true;
    notifyListeners();
    try {
      _workTrendStats = await _service.getWorkingDuration(rangeType: rangeType);
    } catch (e) {
      print("Error fetching work trend: $e");
    } finally {
      _isLoadingTrend = false;
      notifyListeners();
    }
  }

  // 获取今日进度
  Future<void> fetchTodayProgress({DateTime? date}) async {
    _isLoadingProgress = true;
    notifyListeners();
    try {
      _todayProgressStats = await _service.getTodayProgress(date: date);
    } catch (e) {
      print("Error fetching today progress: $e");
    } finally {
      _isLoadingProgress = false;
      notifyListeners();
    }
  }

  // 刷新所有
  Future<void> refreshAll() async {
    await Future.wait([
      fetchDailyStats(),
      fetchWorkTrendStats(),
      fetchTodayProgress(),
    ]);
  }
}