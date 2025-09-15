// lib/state_management/user_provider.dart
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:image_duplication_mobile_ui/api/apis.dart';

class UserProvider with ChangeNotifier {
  bool _isLoggedIn = false;
  String _email = '';
  Map<String, dynamic>? _profileData;

  bool get isLoggedIn => _isLoggedIn;
  String get email => _email;
  Map<String, dynamic>? get profileData => _profileData;

  Future<Map<String, dynamic>> login(String email, String password) async {
    final dio = Dio(BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 20),
      headers: ApiConfig.defaultHeaders(),
    ));

    // 1) Force Dio to NOT throw on non-2xx so we can log everything
    dio.options.validateStatus = (status) => true;

    // 2) Full wire-level logs (always on for now)
    dio.interceptors.add(LogInterceptor(
      request: true,
      requestHeader: true,
      requestBody: true,
      responseHeader: false,
      responseBody: true,
      error: true,
      // Route to print() explicitly
      logPrint: (obj) => print(obj),
    ));

    try {
      print('[LOGIN] about to POST ${ApiConfig.baseUrl}${ApiConfig.loginPath}');
      print('[LOGIN] payload: {email: $email, password: <hidden>}');

      final res = await dio.post(
        ApiConfig.loginPath, // e.g. "/auth/login/"
        data: {'email': email, 'password': password},
      );

      // 3) Log raw status & body no matter what
      print('[LOGIN] status: ${res.statusCode}');
      print('[LOGIN] body  : ${res.data}');

      // 4) Treat non-2xx as failures but AFTER logging them
      final code = res.statusCode ?? 0;
      if (code < 200 || code >= 300) {
        final server = res.data;
        final serverMsg = server is Map
            ? (server['detail'] ?? server['message'] ?? server['error'])
            : server?.toString();
        throw Exception('HTTP $code: ${serverMsg ?? 'Login failed.'}');
      }

      // 5) Normalize and update state
      final body = res.data;
      final normalized = body is Map<String, dynamic>
          ? (body['data'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(body['data'])
              : Map<String, dynamic>.from(body))
          : <String, dynamic>{'raw': body};

      _profileData = normalized;
      _email = email;
      _isLoggedIn = true;
      notifyListeners();

      print('[LOGIN] SUCCESS for $email');
      return normalized;
    } on DioException catch (e) {
      // Log DioException with maximum detail
      print('[LOGIN][DioException] type=${e.type} status=${e.response?.statusCode}');
      print('[LOGIN][DioException] data=${e.response?.data}');
      _isLoggedIn = false;
      _email = '';
      _profileData = null;
      notifyListeners();
      // Re-throw with context
      throw Exception('HTTP ${e.response?.statusCode}: ${e.response?.data}');
    } catch (e) {
      // Log any other exception
      print('[LOGIN][Exception] $e');
      _isLoggedIn = false;
      _email = '';
      _profileData = null;
      notifyListeners();
      rethrow;
    }
  }

  void setLoggedIn(String email, {Map<String, dynamic>? profile}) {
    _email = email;
    _profileData = profile;
    _isLoggedIn = true;
    print('[SET LOGGED IN] $email profile=${profile != null}');
    notifyListeners();
  }

  void logout() {
    print('[LOGOUT] $email');
    _isLoggedIn = false;
    _email = '';
    _profileData = null;
    notifyListeners();
  }
}
