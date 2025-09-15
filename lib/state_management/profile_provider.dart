import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api/api_client.dart';
import '../api/api_result.dart';

/// SharedPreferences keys
const _kUserId    = 'profile_user_id';
const _kFirstName = 'profile_first_name';
const _kLastName  = 'profile_last_name';
const _kEmail     = 'profile_email';
const _kSchool    = 'profile_school';
const _kPhoto     = 'profile_photo'; // can be http(s) URL or local file path

class ProfileProvider extends ChangeNotifier {
  final ApiClient _api;

  ProfileProvider(this._api);

  // UI state
  bool loading = false;
  String? error;

  // Model
  int userId = 1; // For DummyJSON testing (/users/1)
  String firstName = '';
  String lastName  = '';
  String phone     = '';
  String email     = '';
  String school    = '';
  /// photo can be:
  /// - http(s) URL (from server), or
  /// - local file path (picked by user). We persist the string either way.
  String photo = '';

  // Convenience
  bool get hasNetworkPhoto => photo.startsWith('http');
  bool get hasLocalPhoto   => !hasNetworkPhoto && photo.isNotEmpty;
  File? get localPhotoFile => hasLocalPhoto ? File(photo) : null;

  /// Initialize:
  /// 1) Load cached values to render immediately.
  /// 2) Then refresh from server (DummyJSON now / Django later).
  Future<void> init() async {
    await _loadFromPrefs();
    notifyListeners();
    await fetchFromServer();
  }

  Future<void> fetchFromServer() async {
    loading = true;
    error = null;
    notifyListeners();

    final ApiResult res = await _api.fetchProfile(userId: userId);
    if (res is ApiOk) {
      try {
        final data = res.data as Map<String, dynamic>;

        // DummyJSON shape: https://dummyjson.com/users/1
        // { "firstName", "lastName", "email", "phone", "image",
        //   "company": { "name": <school>, ... } }

        firstName = (data['firstName'] ?? data['first_name'] ?? firstName).toString();
        lastName  = (data['lastName']  ?? data['last_name']  ?? lastName ).toString();
        email     = (data['email']     ?? email).toString();
        phone     = (data['phone']     ?? phone).toString();
        photo     = (data['image']     ?? photo).toString();

        final company = (data['company'] ?? const {}) as Map<String, dynamic>;
        school = (data['school'] ?? company['name'] ?? school).toString();

        await _saveToPrefs();
      } catch (e) {
        error = 'Profile parsing error: $e';
      }
    } else {
      error = (res as ApiErr).message;
    }

    loading = false;
    notifyListeners();
  }

  /// Update local fields as user types (does not persist yet).
  void updateLocal({
    String? firstName_,
    String? lastName_,
    String? phone_,
    String? email_,
    String? school_,
  }) {
    if (firstName_ != null) firstName = firstName_;
    if (lastName_  != null) lastName  = lastName_;
    if (phone_     != null) phone     = phone_;
    if (email_     != null) email     = email_;
    if (school_    != null) school    = school_;
    notifyListeners();
  }

  /// Set a new local photo path (picked via image_picker). Persist locally.
  Future<void> setLocalPhoto(String filePath) async {
    photo = filePath; // store as-is; not uploaded to mock API (file upload not supported)
    await _saveToPrefs();
    notifyListeners();
  }

  /// Optionally set a network URL photo (if you later allow URL entry).
  Future<void> setPhotoUrl(String url) async {
    photo = url;
    await _saveToPrefs();
    notifyListeners();
  }

  /// Change active user id (handy for testing different dummy users)
  Future<void> setUserId(int id, {bool refresh = true}) async {
    userId = id;
    await _saveToPrefs();
    if (refresh) {
      await fetchFromServer();
    } else {
      notifyListeners();
    }
  }

  /// Persist current state to API (PUT) and cache to SharedPreferences.
  /// NOTE: DummyJSON cannot accept a binary upload; if `photo` is a local file path,
  /// we DO NOT send it to the mock API. If it's an http(s) URL, we include it as 'image'.
  Future<void> saveToServer() async {
    loading = true;
    error = null;
    notifyListeners();

    final payload = <String, dynamic>{
      'firstName': firstName,
      'lastName':  lastName,
      'email':     email,
      'company': {
        'name': school,
      },
      if (hasNetworkPhoto) 'image': photo,
    };

    final ApiResult res =
        await _api.updateProfile(userId: userId, payload: payload);

    if (res is ApiOk) {
      await _saveToPrefs();
    } else {
      error = (res as ApiErr).message;
    }

    loading = false;
    notifyListeners();
  }

  // ------------------------ Persistence ------------------------

  Future<void> _saveToPrefs() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kUserId, userId);
    await p.setString(_kFirstName, firstName);
    await p.setString(_kLastName,  lastName);
    await p.setString(_kEmail,     email);
    await p.setString(_kSchool,    school);
    await p.setString(_kPhoto,     photo);
  }

  Future<void> _loadFromPrefs() async {
    final p = await SharedPreferences.getInstance();
    userId    = p.getInt(_kUserId)        ?? userId;
    firstName = p.getString(_kFirstName)  ?? firstName;
    lastName  = p.getString(_kLastName)   ?? lastName;
    email     = p.getString(_kEmail)      ?? email;
    school    = p.getString(_kSchool)     ?? school;
    photo     = p.getString(_kPhoto)      ?? photo;
  }
}
