import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/utils/colors.dart';

import 'screens/login_screen.dart';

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
      home: const LoginScreen(),
    );
  }
}
