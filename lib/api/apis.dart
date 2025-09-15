// ================== API CONFIG (single source of truth) ==================
// Change BASE_URL or any endpoint path here to affect the whole app.

class ApiConfig {
  // --- Base URL ---
  // Your Django backend URL
  static const String baseUrl = "https://ISHTIAQ.pythonanywhere.com/api";

  // --- Authentication Endpoints ---
  static const String loginPath    = "/auth/login/";     // User login:contentReference[oaicite:1]{index=1}
  static const String registerPath = "/auth/register/";  // User registration:contentReference[oaicite:2]{index=2}

  // --- Image Operations ---
  static const String uploadImagePath   = "/images/";             // Upload new image:contentReference[oaicite:3]{index=3}
  static const String listImagesPath    = "/images/";             // List all images:contentReference[oaicite:4]{index=4}
  static const String recentImagesPath  = "/images/recent/";      // Get recent images:contentReference[oaicite:5]{index=5}
  static const String comparePath       = "/compare/";            // Optional compare endpoint if implemented
  static const String imageDetailPath   = "/images/";             // Use '/images/{id}/' for details:contentReference[oaicite:6]{index=6}

  // --- School Management ---
  static const String schoolsPath       = "/schools/";            // List/create schools:contentReference[oaicite:7]{index=7}

  // --- Notifications ---
  static const String notificationsPath = "/notifications/";      // List/create notifications:contentReference[oaicite:8]{index=8}

  // --- Reports ---
  static const String reportsPath       = "/reports/";            // List/create reports:contentReference[oaicite:9]{index=9}
  static const String reportsSummary    = "/reports/summary/";    // Daily summary:contentReference[oaicite:10]{index=10}

  // --- Status / Health Check ---
  static const String statusPath        = "/status/";             // Optional health endpoint

  // --- Default headers ---
  static Map<String, String> defaultHeaders({String? token}) {
    return {
      "Accept": "application/json",
      "Content-Type": "application/json",
      if (token != null) "Authorization": "Bearer $token",
    };
  }

}
