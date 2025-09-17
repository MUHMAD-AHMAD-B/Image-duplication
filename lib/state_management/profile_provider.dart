import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

import 'package:image_duplication_mobile_ui/api/api_client.dart';
import 'package:image_duplication_mobile_ui/api/api_result.dart';

class School {
  final int id;
  final String name;
  const School({required this.id, required this.name});

  factory School.fromMap(Map m) {
    final idRaw = m['id'];
    final nameRaw = m['name'] ?? m['title'] ?? m['school_name'] ?? '';
    return School(
      id: idRaw is int ? idRaw : int.tryParse(idRaw?.toString() ?? '') ?? -1,
      name: nameRaw.toString(),
    );
  }

  @override
  String toString() => name;
}

/// ProfileProvider
/// - Holds editable profile fields
/// - Fetches & updates user profile
/// - Fetches schools list; saves by `school_id`
class ProfileProvider extends ChangeNotifier {
  ProfileProvider(ApiClient api) : _api = api;

  final ApiClient _api;

  // ----- UI state -----
  bool loading = false;
  String? error;

  // ----- Profile fields -----
  String firstName = '';
  String lastName  = '';
  String phone     = '';
  String email     = '';

  /// Selected school (both id + display name)
  int?   schoolId;
  String schoolName = '';

  // ----- Schools list for dropdown -----
  bool schoolsLoading = false;
  List<School> schools = const [];

  // ===== Public API =====

  Future<void> fetchFromServer({required int userId}) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      final ApiResult res = await _api.get('/users/$userId/');

      if (res is ApiErr) { error = res.message; return; }
      if (res is! ApiOk) { error = 'Unexpected response'; return; }

      final dynamic body = res.data;
      final Map<String, dynamic> data =
          (body is Map<String, dynamic> && body['data'] is Map<String, dynamic>)
              ? (body['data'] as Map<String, dynamic>)
              : (body is Map<String, dynamic> ? body : <String, dynamic>{});

      _applyServerJson(data);
    } catch (e) {
      error = _friendlyError(e);
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Loads schools for dropdown.
  /// Adjust the endpoint if yours differs. Expected response:
  /// - either: [{id, name}, ...]
  /// - or:     { results: [{id, name}, ...], ... }
  Future<void> fetchSchools() async {
    schoolsLoading = true;
    notifyListeners();

    try {
      final ApiResult res = await _api.get('/schools/');

      if (res is ApiErr) {
        // keep prior list; surface error lightly
        error = 'Could not load schools: ${res.message}';
        return;
      }
      if (res is! ApiOk) {
        error = 'Unexpected schools response';
        return;
      }

      final data = res.data;
      List raw;
      if (data is List) {
        raw = data;
      } else if (data is Map && data['results'] is List) {
        raw = data['results'] as List;
      } else {
        raw = const [];
      }

      schools = raw
          .whereType<Map>()
          .map((m) => School.fromMap(m))
          .where((s) => s.id > 0 && s.name.isNotEmpty)
          .toList();
    } catch (e) {
      error = _friendlyError(e);
    } finally {
      schoolsLoading = false;
      notifyListeners();
    }
  }

  /// Save current local state to server (PUT). Sends `school_id` if set.
  Future<void> saveToServer({required int userId}) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      final payload = {
        'first_name': firstName,
        'last_name':  lastName,
        'phone':      phone,
        'email':      email,
        if (schoolId != null) 'school_id': schoolId, // <- important
      };

      final ApiResult res = await _api.put('/users/$userId/', data: payload);

      if (res is ApiErr) { error = res.message; return; }
      if (res is! ApiOk) { error = 'Unexpected response'; return; }

      final dynamic body = res.data;
      final Map<String, dynamic> data =
          (body is Map<String, dynamic> && body['data'] is Map<String, dynamic>)
              ? (body['data'] as Map<String, dynamic>)
              : (body is Map<String, dynamic> ? body : <String, dynamic>{});

      _applyServerJson(data);
    } catch (e) {
      error = _friendlyError(e);
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Push edits from UI into local state (does not call server).
  void updateLocal({
    String? firstName_,
    String? lastName_,
    String? phone_,
    String? email_,
  }) {
    if (firstName_ != null) firstName = firstName_;
    if (lastName_  != null) lastName  = lastName_;
    if (phone_     != null) phone     = phone_;
    if (email_     != null) email     = email_;
    notifyListeners();
  }

  /// Called when user picks a school from dropdown.
  void setSchoolById(int? id) {
    schoolId = id;
    if (id == null) {
      schoolName = '';
    } else {
      final m = schools.firstWhere(
        (s) => s.id == id,
        orElse: () => School(id: id, name: schoolName),
      );
      schoolName = m.name;
    }
    notifyListeners();
  }

  // ===== Helpers =====

  void _applyServerJson(Map<String, dynamic> j) {
    firstName = (j['first_name'] ?? j['firstName'] ?? firstName).toString();
    lastName  = (j['last_name']  ?? j['lastName']  ?? lastName ).toString();
    phone     = (j['phone']      ?? phone).toString();
    email     = (j['email']      ?? email).toString();

    final s = j['school'];
    if (s is Map) {
      // try to read both id + name
      final sid = s['id'];
      schoolId = sid is int ? sid : int.tryParse(sid?.toString() ?? '');
      schoolName = (s['name'] ?? s['title'] ?? s['school_name'] ?? '').toString();
    } else if (s is String) {
      // sometimes server returns a name only
      schoolId = j['school_id'] is int ? j['school_id'] as int? : int.tryParse('${j['school_id']}');
      schoolName = s;
    } else {
      // id may be separate
      schoolId = j['school_id'] is int ? j['school_id'] as int? : int.tryParse('${j['school_id']}');
      // If you expose separate school_name, pick it:
      schoolName = (j['school_name'] ?? '').toString();
    }
  }

  String _friendlyError(Object e) {
    if (e is DioException) {
      final code = e.response?.statusCode;
      final msg  = e.response?.data is Map
          ? (e.response?.data['message'] ?? e.message)
          : e.message;
      return 'Server error${code != null ? ' ($code)' : ''}: ${msg ?? 'unexpected error'}';
    }
    return 'Unexpected error: $e';
  }
}
