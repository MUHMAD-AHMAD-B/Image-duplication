// ================== API CONFIG (single source of truth) ==================
// Change BASE_URL or any endpoint path here to affect the whole app.

class ApiConfig {
  // --- Base URL ---
  // Keep trailing '/api' or '/api/' — client normalizes to ensure a single trailing slash.
  static const String baseUrl = "http://192.168.100.129:8000/api";
  static String profileOf(int id) => '/users/$id/'; // baseUrl already has '/api'


  // --- Authentication Endpoints ---
  static const String loginPath           = "/auth/login/";           // POST
  static const String registerPath        = "/auth/register/";        // POST
  static const String changePasswordPath  = "/change-password/"; // POST

  // --- Forgot Password (OTP flow) ---
  static const String requestResetPath      = "/request-reset/";      // POST { email }
  static const String verifyOtpPath         = "/verify-otp/";         // POST { email, otp }
  static const String resetPasswordOtpPath  = "/reset-password/";     // POST { reset_token, new_password }

  // --- Image Operations ---
  static const String uploadImagePath   = "/images/";             // POST multipart
  static const String listImagesPath    = "/images/";             // GET
  static const String recentImagesPath  = "/images/recent/";      // GET ?user_id=
  static const String comparePath       = "/compare-images/";     // POST multipart
  static const String imageDetailPath   = "/images/";             // GET/DELETE /images/{id}/

  // --- School Management ---
  static const String schoolsPath       = "/schools/";            // GET/POST/PUT/DELETE

  // --- Notifications ---
  static const String notificationsPath = "/notifications/";      // GET/POST/mark-sent

  // --- Reports ---
  static const String reportsPath       = "/reports/";            // GET/POST
  static const String reportsSummary    = "/reports/summary/";    // GET

  // --- Status / Health Check (optional) ---
  static const String statusPath        = "/status/";             // GET (if implemented)

  // --- Default headers ---
  static Map<String, String> defaultHeaders({String? token}) {
    return {
      "Accept": "application/json",
      "Content-Type": "application/json", // overridden for multipart
      if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
    };
  }
}
