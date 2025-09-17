// lib/main.dart
import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/screens/ChangePassword_screen.dart';
import 'package:provider/provider.dart';
import 'package:image_duplication_mobile_ui/state_management/user_provider.dart';
import 'package:image_duplication_mobile_ui/state_management/profile_provider.dart';
import 'package:image_duplication_mobile_ui/api/api_client.dart';
import 'package:image_duplication_mobile_ui/screens/FAQ_screen.dart';
import 'package:image_duplication_mobile_ui/screens/alerts_screen.dart';
import 'package:image_duplication_mobile_ui/screens/camera_screen.dart';
import 'package:image_duplication_mobile_ui/screens/compare_screen.dart';
import 'package:image_duplication_mobile_ui/screens/forget_password_screen.dart';
import 'package:image_duplication_mobile_ui/screens/gallery_screen.dart';
import 'package:image_duplication_mobile_ui/screens/history_screen.dart';
import 'package:image_duplication_mobile_ui/screens/home_screen.dart';
import 'package:image_duplication_mobile_ui/screens/profile_screen.dart';
import 'package:image_duplication_mobile_ui/screens/setting_screen.dart';
import 'package:image_duplication_mobile_ui/screens/signup_screen.dart';
import 'package:image_duplication_mobile_ui/screens/login_screen.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppRoot());
}

class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // 1) Provide a single ApiClient for the whole app
        Provider<ApiClient>(create: (_) => ApiClient()),

        // 2) Your other providers
        ChangeNotifierProvider<UserProvider>(create: (_) => UserProvider()),

        // 3) Reuse the same ApiClient inside ProfileProvider
        ChangeNotifierProvider<ProfileProvider>(
          create: (ctx) => ProfileProvider(ctx.read<ApiClient>()),
        ),
      ],
      child: const MyApp(),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Image Duplication',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColours.outerDark,
      ),
      initialRoute: R.login,
      routes: {
        R.login: (_) => const LoginScreen(),
        R.signup: (_) => const SignupScreen(),
        R.forget: (_) => const ForgetPasswordScreen(),
        R.changepass: (_) => const ChangePasswordScreen(), // uses context.read<ApiClient>()
        R.faq: (_) => const FaqScreen(),
        R.home: (_) => const HomeScreen(),
        R.profile: (_) => const ProfileScreen(),
        R.settings: (_) => const SettingsScreen(),
        R.history: (_) => const HistoryScreen(),
        R.duplicateAlert: (_) => const AlertScreen(),
        R.camera: (_) => const CameraPage(),
        R.compare: (_) => const ComparisonScreen(),
        R.gallery: (_) => const GalleryScreen(),
      },
      onUnknownRoute: (settings) =>
          MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }
}
