import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/user.dart';

class AuthService {
  final Dio _dio = DioClient().dio;

  // 登录
  Future<String> login(String email, String password) async {
    try {
      // OAuth2 表单提交
      final response = await _dio.post(
        ApiConstants.login,
        data: {
          'username': email, // OAuth2 规范字段名为 username
          'password': password,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType, // 关键：表单格式
        ),
      );

      // 返回 access_token
      return response.data['access_token'];
    } catch (e) {
      rethrow;
    }
  }

  // 获取当前用户信息
  Future<User> getMe() async {
    try {
      final response = await _dio.get(ApiConstants.me);
      return User.fromJson(response.data);
    } catch (e) {
      rethrow;
    }
  }
}