import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/time_block.dart';

class TimeBlockService {
  final Dio _dio = DioClient().dio;

  // 查询时间块
  Future<List<TimeBlock>> getBlocks({
    DateTime? startTime,
    DateTime? endTime,
    String? title,
    int? status,
  }) async {
    try {
      final response = await _dio.get(
        ApiConstants.timeBlockSearch,
        queryParameters: {
          if (startTime != null) 'start_time': startTime.toIso8601String(),
          if (endTime != null) 'end_time': endTime.toIso8601String(),
          if (title != null && title.isNotEmpty) 'title': title,
          if (status != null) 'status': status,
        },
      );
      
      return (response.data as List)
          .map((e) => TimeBlock.fromJson(e))
          .toList();
    } catch (e) {
      rethrow;
    }
  }

  // 创建时间块
  Future<TimeBlock> createBlock(TimeBlock block) async {
    try {
      final response = await _dio.post(
        ApiConstants.timeBlocks,
        data: block.toJson(),
      );
      return TimeBlock.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }

  // 更新时间块
  Future<TimeBlock> updateBlock(int id, Map<String, dynamic> updates) async {
    try {
      final response = await _dio.patch(
        '${ApiConstants.timeBlocks}$id',
        data: updates,
      );
      return TimeBlock.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }

  // 删除时间块
  Future<void> deleteBlock(int id) async {
    try {
      await _dio.delete('${ApiConstants.timeBlocks}$id');
    } catch (e) {
      rethrow;
    }
  }
}