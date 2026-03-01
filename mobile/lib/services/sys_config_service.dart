import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/sys_config.dart';

class SysConfigService {
  final Dio _dio = DioClient().dio;

  Future<SysConfig> getSettings() async {
    try {
      final response = await _dio.get(ApiConstants.settings);
      return SysConfig.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }

  Future<SysConfig> updateSettings(Map<String, dynamic> data) async {
    try {
      final response = await _dio.patch(
        ApiConstants.settings,
        data: data,
      );
      return SysConfig.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }
}