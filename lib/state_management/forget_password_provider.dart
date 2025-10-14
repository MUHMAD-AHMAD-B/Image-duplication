import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:image_duplication_mobile_ui/api/api_client.dart';
import 'package:image_duplication_mobile_ui/api/api_result.dart';

enum FPStage { email, otp, reset }

class ForgetPasswordProvider extends ChangeNotifier {
  final ApiClient _api = ApiClient();

  FPStage stage = FPStage.email;
  bool busy = false;
  String? resetToken;
  int secondsLeft = 0;
  Timer? _resendTimer;

  String? lastError;
  String? lastMessage;

  Future<void> requestOtp(String email) async {
    lastError = null;
    lastMessage = null;

    if (email.trim().isEmpty) {
      lastError = "Please enter your email.";
      notifyListeners();
      return;
    }

    busy = true;
    notifyListeners();
    final res = await _api.requestPasswordReset(email: email.trim());
    busy = false;

    if (res is ApiOk) {
      stage = FPStage.otp;
      lastMessage = "OTP sent to your email.";
      _startCooldown();
    } else if (res is ApiErr) {
      lastError = res.message;
    }
    notifyListeners();
  }

  Future<void> verifyOtp(String email, String otp) async {
    lastError = null;
    lastMessage = null;

    if (otp.length != 6) {
      lastError = "Please enter the 6-digit OTP.";
      notifyListeners();
      return;
    }

    busy = true;
    notifyListeners();
    final res = await _api.verifyOtp(email: email.trim(), otp: otp.trim());
    busy = false;

    if (res is ApiOk) {
      final data = res.data;
      final token = (data is Map && data['reset_token'] is String)
          ? data['reset_token'] as String
          : null;
      if (token != null && token.isNotEmpty) {
        resetToken = token;
        stage = FPStage.reset;
        lastMessage = "OTP verified. Enter your new password.";
      } else {
        lastError = "OTP verified but missing reset token.";
      }
    } else if (res is ApiErr) {
      lastError = res.message;
    }
    notifyListeners();
  }

  Future<void> resetPassword(String newPw, String confirmPw) async {
    lastError = null;
    lastMessage = null;

    if (newPw.isEmpty || confirmPw.isEmpty) {
      lastError = "Please fill both password fields.";
      notifyListeners();
      return;
    }
    if (newPw != confirmPw) {
      lastError = "New and confirm password do not match.";
      notifyListeners();
      return;
    }
    if (resetToken == null) {
      lastError = "Missing reset token. Please verify OTP again.";
      notifyListeners();
      return;
    }

    busy = true;
    notifyListeners();
    final res = await _api.resetPasswordWithToken(
      resetToken: resetToken!,
      newPassword: newPw,
    );
    busy = false;

    if (res is ApiOk) {
      lastMessage = "Password changed successfully.";
    } else if (res is ApiErr) {
      lastError = res.message;
    }
    notifyListeners();
  }

  void _startCooldown() {
    _resendTimer?.cancel();
    secondsLeft = 30;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (secondsLeft <= 1) {
        t.cancel();
        secondsLeft = 0;
      } else {
        secondsLeft--;
      }
      notifyListeners();
    });
  }

  Future<void> resendOtp(String email) async {
    if (secondsLeft > 0) return;
    await requestOtp(email);
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    super.dispose();
  }
  void backToEmail() {
  stage = FPStage.email;
  notifyListeners();
}

}

