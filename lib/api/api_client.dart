// lib/api/api_client.dart
import 'dart:io';
import 'package:dio/dio.dart';

import 'package:image_duplication_mobile_ui/api/api_result.dart';
import 'package:image_duplication_mobile_ui/api/apis.dart';

/// Unified API client for the Image Duplication app.
/// - Uses ApiConfig for baseUrl/paths and default headers.
/// - Handles both wrapped responses {success, message, data} and raw bodies.
/// - Provides safe URL joining (never drops '/api').
/// - Exposes an optional auth token setter.
///
/// NOTE: Keep ApiConfig paths with leading slashes if you like; this client
/// will strip them before calling Dio so '/api' is preserved in baseUrl.
class ApiClient {
  late final Dio _dio;

  ApiClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _normalizeBase(ApiConfig.baseUrl),
        connectTimeout: const Duration(milliseconds: 8000),
        receiveTimeout: const Duration(milliseconds: 8000),
        headers: ApiConfig.defaultHeaders(),
      ),
    );

    // 🔍 Verbose logging to diagnose 4xx/5xx (URL, headers, body, response)
    _dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestHeader: true,
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        error: true,
      ),
    );

    // Allow reading response bodies even on non-2xx (we return ApiErr ourselves)
    _dio.options.validateStatus = (code) => true;
  }

  /// If you need to set/clear a bearer token after login/logout.
  void setAuthToken(String? token) {
    _dio.options.headers = ApiConfig.defaultHeaders(token: token);
  }

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  /// Ensure trailing slash once.
  static String _normalizeBase(String base) {
    return base.endsWith('/') ? base : '$base/';
  }

  /// Strip any leading '/' so Dio preserves '/api' in baseUrl.
  static String _p(String path) => path.startsWith('/') ? path.substring(1) : path;

  /// Standard "2xx OK" check.
  static bool _isOk(Response resp) {
    final code = resp.statusCode ?? 0;
    return code >= 200 && code < 300;
  }

  /// Unwraps {success, message, data} into .data, or returns body as-is.
  static dynamic _unwrap(dynamic body) {
    if (body is Map && body.containsKey('data')) return body['data'];
    return body;
  }

  /// Turn any error into ApiErr with a human-friendly message.
  ApiErr _dioErr(Object e, {String fallback = 'Something went wrong'}) {
    if (e is DioException) {
      final code = e.response?.statusCode;
      final data = e.response?.data;
      final msgFromServer = (data is Map && data['message'] is String)
          ? data['message'] as String
          : data?.toString();
      final reason = msgFromServer ??
          e.message ??
          (code != null ? 'HTTP $code' : null) ??
          fallback;
      return ApiErr(message: reason);
    }
    return ApiErr(message: e.toString());
  }

  // ---------------------------------------------------------------------------
  // AUTH
  // ---------------------------------------------------------------------------

  /// POST /auth/register/
  /// Body: first_name, last_name, email, password, role?, school (int)
  Future<ApiResult> registerUser({
    required String firstName,
    required String lastName,
    required String email,
    required int schoolId,
    required String password,
    String role = 'uploader',
  }) async {
    try {
      final resp = await _dio.post(
        _p(ApiConfig.registerPath),
        data: {
          'first_name': firstName,
          'last_name': lastName,
          'email': email,
          'password': password,
          'role': role,
          'school': schoolId,
        },
      );
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Failed to register user');
    }
  }

  /// POST /auth/login/  { email, password }
  Future<ApiResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final resp = await _dio.post(
        _p(ApiConfig.loginPath),
        data: {'email': email, 'password': password},
      );
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Login failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Login error');
    }
  }

  // ---------------------------------------------------------------------------
  // USERS (acts as "Profile")
  // ---------------------------------------------------------------------------

  /// GET /users/{id}/
  Future<ApiResult> getUser({required int userId}) async {
    try {
      final resp = await _dio.get(_p('users/$userId/'));
      return (resp.statusCode == 200)
          ? ApiOk(data: resp.data)
          : ApiErr(message: 'Failed to fetch user: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Failed to fetch user');
    }
  }

  /// PUT /users/{id}/
  Future<ApiResult> updateUser({
    required int userId,
    required Map<String, dynamic> payload,
  }) async {
    try {
      final resp = await _dio.put(_p('users/$userId/'), data: payload);
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Failed to update user');
    }
  }

  // ---------------------------------------------------------------------------
  // SCHOOLS
  // ---------------------------------------------------------------------------

  /// GET /schools/
  /// Returns a List of schools (each item has id, name, address...)
  Future<ApiResult> getSchools() async {
    try {
      final resp = await _dio.get(_p(ApiConfig.schoolsPath));
      if (!_isOk(resp)) return ApiErr(message: 'Failed to load schools: ${resp.statusCode} ${resp.data}');
      final data = _unwrap(resp.data);
      if (data is List) return ApiOk(data: data);
      return ApiOk(data: <dynamic>[]); // fallback shape
    } catch (e) {
      return _dioErr(e, fallback: 'Failed to load schools');
    }
  }

  /// POST /schools/   { name, address? }
  Future<ApiResult> createSchool({required String name, String? address}) async {
    try {
      final resp = await _dio.post(
        _p(ApiConfig.schoolsPath),
        data: {'name': name, if (address != null) 'address': address},
      );
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Create school failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Create school error');
    }
  }

  /// GET /schools/{id}/
  Future<ApiResult> getSchool({required int schoolId}) async {
    try {
      final resp = await _dio.get(_p('${ApiConfig.schoolsPath}${schoolId.toString()}/'));
      return (resp.statusCode == 200)
          ? ApiOk(data: resp.data)
          : ApiErr(message: 'Failed to fetch school: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Failed to fetch school');
    }
  }

  /// PUT /schools/{id}/
  Future<ApiResult> updateSchool({
    required int schoolId,
    required String name,
    required String address,
  }) async {
    try {
      final resp = await _dio.put(
        _p('${ApiConfig.schoolsPath}${schoolId.toString()}/'),
        data: {'name': name, 'address': address},
      );
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Update school failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Update school error');
    }
  }

  /// DELETE /schools/{id}/
  Future<ApiResult> deleteSchool({required int schoolId}) async {
    try {
      final resp = await _dio.delete(_p('${ApiConfig.schoolsPath}${schoolId.toString()}/'));
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Delete school failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Delete school error');
    }
  }

  // ---------------------------------------------------------------------------
  // IMAGES
  // ---------------------------------------------------------------------------

  /// GET /images/
  Future<ApiResult> listImages() async {
    try {
      final resp = await _dio.get(_p(ApiConfig.listImagesPath));
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'List images failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'List images error');
    }
  }

  /// GET /images/recent/?user_id={userId}
  Future<ApiResult> getRecentImages({required int userId}) async {
    try {
      final resp = await _dio.get(
        _p(ApiConfig.recentImagesPath),
        queryParameters: {'user_id': userId},
      );
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Recent images failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Recent images error');
    }
  }

  /// GET /images/{id}/
  Future<ApiResult> getImage({required int imageId}) async {
    try {
      final resp = await _dio.get(_p('${ApiConfig.imageDetailPath}${imageId.toString()}/'));
      return (resp.statusCode == 200)
          ? ApiOk(data: resp.data)
          : ApiErr(message: 'Get image failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Get image error');
    }
  }

  /// DELETE /images/{id}/
  Future<ApiResult> deleteImage({required int imageId}) async {
    try {
      final resp = await _dio.delete(_p('${ApiConfig.imageDetailPath}${imageId.toString()}/'));
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Delete image failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Delete image error');
    }
  }

  /// POST /images/ (multipart)
  /// Fields:
  ///  - image_file: file
  ///  - attendence: int (as string)
  ///  - user_id?: int
  Future<ApiResult> uploadImage({
    required File imageFile,
    required int attendance,
    int? userId,
  }) async {
    try {
      final form = FormData.fromMap({
        'image_file': await MultipartFile.fromFile(imageFile.path),
        'attendence': attendance.toString(),
        if (userId != null) 'user_id': userId.toString(),
      });

      // For multipart, override content-type header
      final resp = await _dio.post(
        _p(ApiConfig.uploadImagePath),
        data: form,
        options: Options(
          headers: {
            ..._dio.options.headers,
            'Content-Type': 'multipart/form-data',
          },
        ),
      );
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Upload image failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Upload image error');
    }
  }

  // ---------------------------------------------------------------------------
  // NOTIFICATIONS
  // ---------------------------------------------------------------------------

  /// GET /notifications/
  Future<ApiResult> getNotifications() async {
    try {
      final resp = await _dio.get(_p(ApiConfig.notificationsPath));
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Get notifications failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Get notifications error');
    }
  }

  /// POST /notifications/
  /// { type: 'duplicate_alert' | 'daily_report', message, user_id?, image_id? }
  Future<ApiResult> createNotification({
    required String type,
    required String message,
    int? userId,
    int? imageId,
  }) async {
    try {
      final resp = await _dio.post(
        _p(ApiConfig.notificationsPath),
        data: {
          'type': type,
          'message': message,
          if (userId != null) 'user_id': userId,
          if (imageId != null) 'image_id': imageId,
        },
      );
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Create notification failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Create notification error');
    }
  }

  /// GET /notifications/{id}/
  Future<ApiResult> getNotification({required int notificationId}) async {
    try {
      final resp = await _dio.get(_p('${ApiConfig.notificationsPath}${notificationId.toString()}/'));
      return (resp.statusCode == 200)
          ? ApiOk(data: resp.data)
          : ApiErr(message: 'Get notification failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Get notification error');
    }
  }

  /// DELETE /notifications/{id}/
  Future<ApiResult> deleteNotification({required int notificationId}) async {
    try {
      final resp = await _dio.delete(_p('${ApiConfig.notificationsPath}${notificationId.toString()}/'));
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Delete notification failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Delete notification error');
    }
  }

  /// POST /notifications/{id}/mark-sent/
  Future<ApiResult> markNotificationSent({required int notificationId}) async {
    try {
      final path = '${ApiConfig.notificationsPath}${notificationId.toString()}/mark-sent/';
      final resp = await _dio.post(_p(path));
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Mark sent failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Mark sent error');
    }
  }

  // ---------------------------------------------------------------------------
  // REPORTS
  // ---------------------------------------------------------------------------

  /// GET /reports/
  Future<ApiResult> getReports() async {
    try {
      final resp = await _dio.get(_p(ApiConfig.reportsPath));
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Get reports failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Get reports error');
    }
  }

  /// POST /reports/
  /// { report_date: "YYYY-MM-DD", total_uploads: int, total_duplicates: int, report_path: "..." }
  Future<ApiResult> createReport({
    required String reportDate,
    required int totalUploads,
    required int totalDuplicates,
    required String reportPath,
  }) async {
    try {
      final resp = await _dio.post(
        _p(ApiConfig.reportsPath),
        data: {
          'report_date': reportDate,
          'total_uploads': totalUploads,
          'total_duplicates': totalDuplicates,
          'report_path': reportPath,
        },
      );
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Create report failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Create report error');
    }
  }

  /// GET /reports/{id}/
  Future<ApiResult> getReport({required int reportId}) async {
    try {
      final resp = await _dio.get(_p('${ApiConfig.reportsPath}${reportId.toString()}/'));
      return (resp.statusCode == 200)
          ? ApiOk(data: resp.data)
          : ApiErr(message: 'Get report failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Get report error');
    }
  }

  /// DELETE /reports/{id}/
  Future<ApiResult> deleteReport({required int reportId}) async {
    try {
      final resp = await _dio.delete(_p('${ApiConfig.reportsPath}${reportId.toString()}/'));
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Delete report failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Delete report error');
    }
  }

  /// GET /reports/summary/
  Future<ApiResult> getDailySummary() async {
    try {
      final resp = await _dio.get(_p(ApiConfig.reportsSummary));
      return _isOk(resp) ? ApiOk(data: resp.data) : ApiErr(message: 'Summary failed: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Summary error');
    }
  }

  // ---------------------------------------------------------------------------
  // STATUS / HEALTH (optional; only if implemented on backend)
  // ---------------------------------------------------------------------------

  Future<ApiResult> status() async {
    try {
      final resp = await _dio.get(_p(ApiConfig.statusPath));
      return (resp.statusCode == 200)
          ? ApiOk(data: resp.data)
          : ApiErr(message: 'Status: ${resp.statusCode} ${resp.data}');
    } catch (e) {
      return _dioErr(e, fallback: 'Status error');
    }
  }

  // ---------------------------------------------------------------------------
  // Back-compat aliases for older provider code
  // ---------------------------------------------------------------------------

  // fetchProfile -> getUser
  Future<ApiResult> fetchProfile({required int userId}) {
    return getUser(userId: userId);
  }

  // updateProfile -> updateUser
  Future<ApiResult> updateProfile({
    required int userId,
    required Map<String, dynamic> payload,
  }) {
    return updateUser(userId: userId, payload: payload);
  }
}
