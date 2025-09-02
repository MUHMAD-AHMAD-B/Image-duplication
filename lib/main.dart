import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/screens/ChangePassword_screen.dart';
import 'package:image_duplication_mobile_ui/screens/FAQ_screen.dart';
import 'package:image_duplication_mobile_ui/screens/alerts_screen.dart';
import 'package:image_duplication_mobile_ui/screens/camera_screen.dart';
import 'package:image_duplication_mobile_ui/screens/forget_password_screen.dart';
import 'package:image_duplication_mobile_ui/screens/history_screen.dart';
import 'package:image_duplication_mobile_ui/screens/home_screen.dart';
import 'package:image_duplication_mobile_ui/screens/profile_screen.dart';
import 'package:image_duplication_mobile_ui/screens/setting_screen.dart';
import 'package:image_duplication_mobile_ui/screens/signup_screen.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/screens/login_screen.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';





void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Image Duplication',
      theme: ThemeData(
        scaffoldBackgroundColor: AppColours.outerDark,
        useMaterial3: true,
      ),
      initialRoute: R.home,    
      routes: {
        R.home:    (_) => const HomeScreen(),
        R.profile: (_) => const ProfileScreen(),
        R.history: (_) => const HistoryScreen(),
        R.settings:(_)=> const SettingsScreen(),
        R.login:   (_) => const LoginScreen(),
        R.forget:  (_) => const ForgetPasswordScreen(),
        R.signup:  (_) => const SignupScreen(),
        R.faq:     (_) => const FaqScreen(),
        R.changepass:     (_) => const ChangePasswordScreen(),
        R.duplicateAlert:     (_) => const AlertScreen(),
        R.camera:     (_) => const CameraPage(),
        

      },
    );
  }
}
