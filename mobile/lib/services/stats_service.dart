import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/stats.dart';

class StatsService {
  final Dio _dio = DioClient().dio;

  // 获取一日时间分配
  Future<DailyTimeDistributionStats> getDailyDistribution({DateTime? date}) async {
    try {
      final response = await _dio.get(
        ApiConstants.statsDaily,
        queryParameters: date != null ? {'date': date.toIso8601String()} : null,
      );
      return DailyTimeDistributionStats.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }

  // 获取工作时长趋势
  Future<WorkingDurationStats> getWorkingDuration({String rangeType = 'week'}) async {
    try {
      final response = await _dio.get(
        ApiConstants.statsWorkTrend,
        queryParameters: {'range_type': rangeType},
      );
      return WorkingDurationStats.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }

  // 获取今日进度
  Future<PlanTodayProcessionStats> getTodayProgress({DateTime? date}) async {
    try {
      final response = await _dio.get(
        ApiConstants.statsTodayProgress,
        queryParameters: date != null ? {'date': date.toIso8601String()} : null,
      );
      return PlanTodayProcessionStats.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }
}