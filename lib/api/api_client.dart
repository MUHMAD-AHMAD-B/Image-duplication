// lib/api/api_client.dart
import 'dart:io';
import 'package:dio/dio.dart';

import 'package:image_duplication_mobile_ui/api/api_result.dart';
import 'package:image_duplication_mobile_ui/api/apis.dart';

/// Unified API client for the Image Duplication app.
/// - Uses ApiConfig for baseUrl/paths and default headers.
/// - Handles both wrapped responses {success, message, data} and raw bodies.
/// - Provides safe URL joining (never drops '/api').
/// - Exposes generic get/post/put/delete helpers for UI/state-layer calls.
class ApiClient {
  late final Dio _dio;

  ApiClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _normalizeBase(ApiConfig.baseUrl),
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: ApiConfig.defaultHeaders(),
        responseType: ResponseType.json,
      ),
    );

    // Verbose logs to diagnose requests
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

    // Read body even on non-2xx (we convert to ApiErr ourselves)
    _dio.options.validateStatus = (code) => true;
  }

  /// Set/Clear bearer token after login/logout. (Preserves other headers)
  void setAuthToken(String? token) {
    final merged = {
      ..._dio.options.headers,
      ...ApiConfig.defaultHeaders(token: token),
    };
    _dio.options.headers = merged;
  }

  // ---------------------------------------------------------------------------
  // Public convenience methods (unwrapped)
  // ---------------------------------------------------------------------------
  Future<ApiResult> get(String path, {Map<String, dynamic>? query}) async {
    try {
      final resp = await _dio.get(_p(path), queryParameters: query);
      return _isOk(resp)
          ? ApiOk(data: _unwrap(resp.data))
          : ApiErr(message: _serverFailMsg(resp));
    } catch (e) {
      return _dioErr(e, fallback: 'GET error');
    }
  }

  Future<ApiResult> post(String path, {dynamic data, Map<String, dynamic>? query, Options? options}) async {
    try {
      final resp = await _dio.post(_p(path), data: data, queryParameters: query, options: options);
      return _isOk(resp)
          ? ApiOk(data: _unwrap(resp.data))
          : ApiErr(message: _serverFailMsg(resp));
    } catch (e) {
      return _dioErr(e, fallback: 'POST error');
    }
  }

  Future<ApiResult> put(String path, {dynamic data, Map<String, dynamic>? query}) async {
    try {
      final resp = await _dio.put(_p(path), data: data, queryParameters: query);
      return _isOk(resp)
          ? ApiOk(data: _unwrap(resp.data))
          : ApiErr(message: _serverFailMsg(resp));
    } catch (e) {
      return _dioErr(e, fallback: 'PUT error');
    }
  }

  Future<ApiResult> delete(String path, {Map<String, dynamic>? query}) async {
    try {
      final resp = await _dio.delete(_p(path), queryParameters: query);
      return _isOk(resp)
          ? ApiOk(data: _unwrap(resp.data))
          : ApiErr(message: _serverFailMsg(resp));
    } catch (e) {
      return _dioErr(e, fallback: 'DELETE error');
    }
  }

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  /// Ensure trailing slash once.
  static String _normalizeBase(String base) => base.endsWith('/') ? base : '$base/';

  /// Strip leading '/' so Dio preserves '/api' in baseUrl.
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

  /// Build absolute URL for media when backend returns relative path.
  static String absoluteMediaUrl(String path) {
    if (path.isEmpty) return path;
    if (path.startsWith('http')) return path;
    final base = _normalizeBase(ApiConfig.baseUrl);
    final pth = path.startsWith('/') ? path.substring(1) : path;
    return '$base$pth';
  }

  /// Human-friendly server failure message (covers common DRF keys).
  static String _serverFailMsg(Response resp) {
    final code = resp.statusCode;
    final data = resp.data;

    String? pickMessageFromMap(Map m) {
      // Common DRF error shapes
      if (m['message'] is String && (m['message'] as String).isNotEmpty) return m['message'];
      if (m['detail'] is String && (m['detail'] as String).isNotEmpty) return m['detail'];
      if (m['non_field_errors'] is List && (m['non_field_errors'] as List).isNotEmpty) {
        return (m['non_field_errors'] as List).first.toString();
      }
      if (m['errors'] is Map && (m['errors'] as Map).isNotEmpty) {
        final errs = m['errors'] as Map;
        final firstKey = errs.keys.first;
        final firstVal = errs[firstKey];
        return '${firstKey.toString()}: ${firstVal.toString()}';
      }
      return null;
    }

    if (data is Map) {
      final msg = pickMessageFromMap(data);
      if (msg != null) return 'HTTP $code: $msg';
    }
    return 'HTTP $code ${data?.toString() ?? ''}'.trim();
  }

  /// Turn any exception into ApiErr.
  ApiErr _dioErr(Object e, {String fallback = 'Something went wrong'}) {
    if (e is DioException) {
      final code = e.response?.statusCode;
      final data = e.response?.data;

      String? fromMessage;
      if (data is Map) {
        // Same keys as _serverFailMsg
        if (data['message'] is String && (data['message'] as String).isNotEmpty) {
          fromMessage = data['message'] as String;
        } else if (data['detail'] is String && (data['detail'] as String).isNotEmpty) {
          fromMessage = data['detail'] as String;
        } else if (data['non_field_errors'] is List && (data['non_field_errors'] as List).isNotEmpty) {
          fromMessage = (data['non_field_errors'] as List).first.toString();
        } else if (data['errors'] is Map && (data['errors'] as Map).isNotEmpty) {
          final firstKey = (data['errors'] as Map).keys.first;
          final firstVal = (data['errors'] as Map)[firstKey];
          fromMessage = '$firstKey: $firstVal';
        }
      }

      final reason = fromMessage ??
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
  Future<ApiResult> registerUser({
    required String firstName,
    required String lastName,
    required String email,
    required int schoolId,
    required String password,
    String role = 'uploader',
  }) async {
    return post(
      ApiConfig.registerPath,
      data: {
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'password': password,
        'role': role,
        'school': schoolId,
      },
    );
  }

  /// POST /auth/login/  { email, password }
Future<ApiResult> login({
  required String email,
  required String password,
}) async {
  try {
    final resp = await _dio.post(
      _p(ApiConfig.loginPath), // should be "/auth/login/"
      data: {
        "email": email.trim(),
        "password": password,
      },
      options: Options(
        headers: {
          ...ApiConfig.defaultHeaders(), // no Authorization here
          "Content-Type": "application/json",
        },
      ),
    );

    if (!_isOk(resp)) {
      return ApiErr(message: _serverFailMsg(resp));
    }

    // API returns { success, message, data: {...} }
    final body = _unwrap(resp.data);

    return ApiOk(data: body);
  } catch (e) {
    return _dioErr(e, fallback: "Login error");
  }
}

  // ---------------------------------------------------------------------------
  // USERS (acts as "Profile")
  // ---------------------------------------------------------------------------

  /// GET /users/{id}/
  Future<ApiResult> getUser({required int userId}) async {
    return get('users/$userId/');
  }

  /// PUT /users/{id}/
  Future<ApiResult> updateUser({
    required int userId,
    required Map<String, dynamic> payload,
  }) async {
    return put('users/$userId/', data: payload);
  }

  // ---------------------------------------------------------------------------
  // SCHOOLS
  // ---------------------------------------------------------------------------

  /// GET /schools/
  Future<ApiResult> getSchools() async {
    final res = await get(ApiConfig.schoolsPath);
    if (res is ApiOk && res.data is! List) {
      return ApiOk(data: <dynamic>[]);
    }
    return res;
  }

  /// POST /schools/
  Future<ApiResult> createSchool({required String name, String? address}) async {
    return post(ApiConfig.schoolsPath, data: {'name': name, if (address != null) 'address': address});
  }

  /// GET /schools/{id}/
  Future<ApiResult> getSchool({required int schoolId}) async {
    return get('${ApiConfig.schoolsPath}$schoolId/');
  }

  /// PUT /schools/{id}/
  Future<ApiResult> updateSchool({
    required int schoolId,
    required String name,
    required String address,
  }) async {
    return put('${ApiConfig.schoolsPath}$schoolId/', data: {'name': name, 'address': address});
  }

  /// DELETE /schools/{id}/
  Future<ApiResult> deleteSchool({required int schoolId}) async {
    return delete('${ApiConfig.schoolsPath}$schoolId/');
  }

  // ---------------------------------------------------------------------------
  // IMAGES
  // ---------------------------------------------------------------------------

  /// GET /images/
  Future<ApiResult> listImages() async {
    return get(ApiConfig.listImagesPath);
  }

  /// GET /images/recent/?user_id={userId}
  Future<ApiResult> getRecentImages({required int userId}) async {
    return get(ApiConfig.recentImagesPath, query: {'user_id': userId});
  }

  /// GET /images/{id}/
  Future<ApiResult> getImage({required int imageId}) async {
    return get('${ApiConfig.imageDetailPath}$imageId/');
  }

  /// DELETE /images/{id}/
  Future<ApiResult> deleteImage({required int imageId}) async {
    return delete('${ApiConfig.imageDetailPath}$imageId/');
  }

  /// POST /images/ (multipart)
  /// Fields the server expects:
  ///  - image_file : file (required)
  ///  - user       : int  (required)
  ///  - attendence : int|string (required by your backend; note spelling)
  ///  - head_count : int  (optional; if your backend uses it)
  ///
  /// Back-compat: accepts deprecated `attendance` and maps it to `attendence`.
  Future<ApiResult> uploadImage({
    required File imageFile,
    required int attendance,
    int? userId,
  }) async {
    try {
      final form = FormData.fromMap({
        'image_file': await MultipartFile.fromFile(
          imageFile.path,
          filename: imageFile.path.split(Platform.pathSeparator).last,
        ),
        'attendence': attendance.toString(),
        if (userId != null) 'user_id': userId.toString(),
      });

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
      return _isOk(resp)
          ? ApiOk(data: _unwrap(resp.data))
          : ApiErr(message: _serverFailMsg(resp));
    } catch (e) {
      return _dioErr(e, fallback: 'Upload image error');
    }
  }

  // ---------------------------------------------------------------------------
  // IMAGE COMPARISON
  // ---------------------------------------------------------------------------

  /// POST /compare-images/  (multipart)
  /// Fields:
  ///  - image1 : file (required)
  ///  - image2 : file (required)
  Future<ApiResult> compareImages({
    required File image1,
    required File image2,
  }) async {
    try {
      final form = FormData.fromMap({
        'image1': await MultipartFile.fromFile(
          image1.path,
          filename: image1.path.split(Platform.pathSeparator).last,
        ),
        'image2': await MultipartFile.fromFile(
          image2.path,
          filename: image2.path.split(Platform.pathSeparator).last,
        ),
      });

      final resp = await _dio.post(
        _p(ApiConfig.comparePath), // "/compare-images/"
        data: form,
        options: Options(
          headers: {
            ..._dio.options.headers,
            'Content-Type': 'multipart/form-data',
          },
          sendTimeout: const Duration(minutes: 2),
          receiveTimeout: const Duration(minutes: 2),
        ),
      );

      return _isOk(resp)
          ? ApiOk(data: _unwrap(resp.data)) // {similarity_percentage, is_duplicate, ...}
          : ApiErr(message: _serverFailMsg(resp));
    } catch (e) {
      return _dioErr(e, fallback: 'Compare images error');
    }
  }

  // ---------------------------------------------------------------------------
  // NOTIFICATIONS
  // ---------------------------------------------------------------------------

  /// GET /notifications/
  Future<ApiResult> getNotifications() async {
    return get(ApiConfig.notificationsPath);
  }

  /// POST /notifications/
  /// { type: 'duplicate_alert' | 'daily_report', message, user_id?, image_id? }
  Future<ApiResult> createNotification({
    required String type,
    required String message,
    int? userId,
    int? imageId,
  }) async {
    return post(
      ApiConfig.notificationsPath,
      data: {
        'type': type,
        'message': message,
        if (userId != null) 'user_id': userId,
        if (imageId != null) 'image_id': imageId,
      },
    );
  }

  /// GET /notifications/{id}/
  Future<ApiResult> getNotification({required int notificationId}) async {
    return get('${ApiConfig.notificationsPath}$notificationId/');
  }

  /// DELETE /notifications/{id}/
  Future<ApiResult> deleteNotification({required int notificationId}) async {
    return delete('${ApiConfig.notificationsPath}$notificationId/');
  }

  /// POST /notifications/{id}/mark-sent/
  Future<ApiResult> markNotificationSent({required int notificationId}) async {
    return post('${ApiConfig.notificationsPath}$notificationId/mark-sent/');
  }

  // ---------------------------------------------------------------------------
  // REPORTS
  // ---------------------------------------------------------------------------

  /// GET /reports/
  Future<ApiResult> getReports() async {
    return get(ApiConfig.reportsPath);
  }

  /// POST /reports/
  Future<ApiResult> createReport({
    required String reportDate,
    required int totalUploads,
    required int totalDuplicates,
    required String reportPath,
  }) async {
    return post(
      ApiConfig.reportsPath,
      data: {
        'report_date': reportDate,
        'total_uploads': totalUploads,
        'total_duplicates': totalDuplicates,
        'report_path': reportPath,
      },
    );
  }

  /// POST /auth/change-password/
  Future<ApiResult> changePassword({
    required String email,
    required String oldPassword,
    required String newPassword,
  }) async {
    return post(
      ApiConfig.changePasswordPath,
      data: {
        'email': email,
        'old_password': oldPassword,
        'new_password': newPassword,
      },
    );
  }

  /// GET /reports/{id}/
  Future<ApiResult> getReport({required int reportId}) async {
    return get('${ApiConfig.reportsPath}$reportId/');
  }

  /// DELETE /reports/{id}/
  Future<ApiResult> deleteReport({required int reportId}) async {
    return delete('${ApiConfig.reportsPath}$reportId/');
  }

  /// GET /reports/summary/
  Future<ApiResult> getDailySummary() async {
    return get(ApiConfig.reportsSummary);
  }

  // ---------------------------------------------------------------------------
  // STATUS / HEALTH (optional)
  // ---------------------------------------------------------------------------

  Future<ApiResult> status() async {
    return get(ApiConfig.statusPath);
  }

  // Back-compat aliases
  Future<ApiResult> fetchProfile({required int userId}) => getUser(userId: userId);
  Future<ApiResult> updateProfile({required int userId, required Map<String, dynamic> payload})
    => updateUser(userId: userId, payload: payload);
}
