import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../core/network/dio_client.dart';
import '../models/user.dart';

class AuthService {
  final Dio _dio = DioClient().dio;

  // 登录
  Future<String> login(String email, String password) async {
    try {
      final response = await _dio.post(
        ApiConstants.login,
        data: {
          'username': email,
          'password': password,
        },
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
        ),
      );
      return response.data['access_token'];
    } catch (e) {
      rethrow;
    }
  }

  // 注册
  Future<User> register(String uname, String email, String password, String? phone) async {
    try {
      final response = await _dio.post(
        ApiConstants.register,
        data: {
          'uname': uname,
          'email': email,
          'pwd': password,
          'phone': phone,
          'access': 1, // 默认普通用户
        },
      );
      return User.fromJson(response.data);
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