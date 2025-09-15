import 'package:dio/dio.dart';
import 'package:image_duplication_mobile_ui/api/apis.dart'; // Contains ApiConfig

/// ===========================================================================
/// AuthService for Django Backend (No Token Storage)
/// • Uses ApiConfig for base URL and login path
/// • Sends credentials directly to backend and returns response data
/// ===========================================================================

class AuthService {
  AuthService._internal();
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;

  // Dio client configured with your base URL
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl, // e.g., "https://ISHTIAQ.pythonanywhere.com/api"
      headers: {'Content-Type': 'application/json'},
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  /// Logs in and returns the raw response data from your backend.
  /// Adjusts field names if backend expects "username" instead of "email".
  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await _dio.post(
      ApiConfig.loginPath, // "/auth/login/"
      data: {
        // Change to 'username' if your backend expects that field
        'email': email,
        'password': password,
      },
    );

    return Map<String, dynamic>.from(res.data as Map);
  }
}
