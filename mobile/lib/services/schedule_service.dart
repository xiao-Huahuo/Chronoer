import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/schedule.dart';

class ScheduleService {
  final Dio _dio = DioClient().dio;

  Future<List<Schedule>> getSchedules() async {
    try {
      final response = await _dio.get(ApiConstants.scheduleSearch);
      return (response.data as List)
          .map((e) => Schedule.fromJson(e))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  Future<Schedule> updateSchedule(int sid, Map<String, dynamic> updates) async {
    try {
      final response = await _dio.patch(
        '${ApiConstants.schedule}$sid',
        data: updates,
      );
      return Schedule.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteSchedule(int sid) async {
    try {
      await _dio.delete('${ApiConstants.schedule}$sid');
    } catch (e) {
      rethrow;
    }
  }
}