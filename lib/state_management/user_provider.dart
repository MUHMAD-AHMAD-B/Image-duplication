// lib/state_management/user_provider.dart
import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/api/apis.dart';
import 'package:image_duplication_mobile_ui/api/api_client.dart';
import 'package:image_duplication_mobile_ui/api/api_result.dart';

class UserProvider with ChangeNotifier {
  // ---------- State ----------
  bool _isLoggedIn = false;
  String _email = '';
  Map<String, dynamic>? _profileData;
  String? _token;
  int? _userId;

  // ---------- Getters ----------
  bool get isLoggedIn => _isLoggedIn;
  String get email => _email;
  Map<String, dynamic>? get profileData => _profileData;
  String? get token => _token;

  /// Best-effort extraction of user id from known shapes:
  /// - { id, ... } OR { user: { id, ... } } OR { data: { id, ... } }
  int? get userId {
    if (_userId != null) return _userId;
    final p = _profileData;
    if (p == null) return null;
    final direct = p['id'];
    if (direct is int) return direct;
    if (direct is String) return int.tryParse(direct);
    final nestedUser = p['user'];
    if (nestedUser is Map && nestedUser['id'] != null) {
      final u = nestedUser['id'];
      if (u is int) return u;
      if (u is String) return int.tryParse(u);
    }
    return null;
  }

  /// Handy display name for UI cards.
  String get displayName {
    final p = _profileData ?? const {};
    final full = p['full_name'];
    if (full is String && full.trim().isNotEmpty) return full.trim();
    final f = (p['first_name'] ?? '').toString();
    final l = (p['last_name'] ?? '').toString();
    final n = '$f $l'.trim();
    return n.isNotEmpty ? n : email;
  }

  // ---------- Actions ----------
  /// Login via ApiClient and normalize response.
  Future<Map<String, dynamic>> login(String email, String password) async {
    final api = ApiClient();

 
    final res = await api.login(email: email, password: password);

    if (res is ApiErr) {

      _reset();
      throw Exception(res.message);
    }

    if (res is! ApiOk) {
      _reset();
      throw Exception('Unexpected login response');
    }

    // Unwrapped data (thanks to ApiClient._unwrap)
    final data = res.data;

    // Common response shapes:
    //  A) { token, user: {...} }
    //  B) { access, refresh, user: {...} }
    //  C) { id, email, ... } (no explicit user wrapper)
    // We'll try to be robust:
    final token = _extractToken(data);
    final profile = _extractProfile(data) ?? (data is Map<String, dynamic> ? data : <String, dynamic>{});

    // Update local state
    _email = email;
    _token = token;
    _profileData = profile;
    _userId = _extractUserId(profile);
    _isLoggedIn = true;

    // Set bearer token globally for next requests
    ApiClient().setAuthToken(token);

    notifyListeners();
    return profile;
  }

  /// Optionally call this after a profile refetch/update.
  void setLoggedIn(String email, {Map<String, dynamic>? profile, String? token}) {
    _email = email;
    _profileData = profile ?? _profileData;
    _token = token ?? _token;
    _userId = _extractUserId(_profileData);
    _isLoggedIn = true;

    if (_token != null) {
      ApiClient().setAuthToken(_token);
    }

    notifyListeners();
  }

  void logout() {
    _reset();
    notifyListeners();
  }

  // ---------- Helpers ----------
  void _reset() {
    _isLoggedIn = false;
    _email = '';
    _profileData = null;
    _token = null;
    _userId = null;
    // Optionally also clear token on ApiClient:
    ApiClient().setAuthToken(null);
  }

  int? _extractUserId(Map<String, dynamic>? profile) {
    if (profile == null) return null;
    final id = profile['id'];
    if (id is int) return id;
    if (id is String) return int.tryParse(id);

    final nested = profile['user'];
    if (nested is Map && nested['id'] != null) {
      final nid = nested['id'];
      if (nid is int) return nid;
      if (nid is String) return int.tryParse(nid);
    }
    return null;
  }

  String? _extractToken(dynamic data) {
    if (data is! Map) return null;
    // Try common keys in order
    final candidates = [
      data['token'],
      data['access'],
      (data['auth'] is Map ? data['auth']['token'] : null),
      (data['data'] is Map ? data['data']['token'] : null),
    ];
    for (final c in candidates) {
      if (c is String && c.trim().isNotEmpty) return c.trim();
    }
    return null;
  }

  Map<String, dynamic>? _extractProfile(dynamic data) {
    if (data is! Map) return null;
    // Prefer 'user' if present
    if (data['user'] is Map) return Map<String, dynamic>.from(data['user'] as Map);
    // Or nested data.user
    if (data['data'] is Map && (data['data'] as Map)['user'] is Map) {
      return Map<String, dynamic>.from((data['data'] as Map)['user'] as Map);
    }
    // Otherwise, if 'id' present, treat entire map as profile
    if (data['id'] != null) return Map<String, dynamic>.from(data);
    return null;
  }
}
