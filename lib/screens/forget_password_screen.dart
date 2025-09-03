import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../utils/colours.dart';
import '../utils/constants.dart';
import '../utils/strings.dart';
import 'login_screen.dart';

class ForgetPasswordScreen extends StatefulWidget {
  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColours.outerDark,
      body: SafeArea(
        child: Center(
          child: Container(
            width: size.width, // Full screen width
            height: size.height, // Full screen height
            decoration: BoxDecoration(
              color: AppColours.innerDark,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Stack(
              children: [
                ClipPath(
                  clipper: _TopLeftGapDiagonalClipper(),
                  child: Container(color: AppColours.accent),
                ),

                Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 24),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // top-left logo
                              Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Image.asset(
                                    'assets/logo.png',
                                    width: 100,
                                    height: 120,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.image_outlined,
                                      color: Colors.white70,
                                      size: 32,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 70),

                              // title
                              const Text(
                                AppStrings.forgotPasswordTitle,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: AppConst.fontPrimary,
                                ),
                              ),
                              const SizedBox(height: 14),

                              // glass box panel
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 300),
                                  child: _GlassPanel(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        const Text(
                                          AppStrings.forgotPasswordSubtitle,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            height: 1.3,
                                            fontFamily: AppConst.fontPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 16),

                                        _GlassTextField(
                                          labelText: AppStrings.emailHint,
                                          keyboardType: TextInputType.emailAddress,
                                          suffixIcon: Icons.mail_outline,
                                          fontFamily: AppConst.fontPrimary,
                                          controller: _emailCtrl,
                                        ),
                                        const SizedBox(height: 14),

                                        _GlassButton(
                                          label: AppStrings.resetPassword,
                                          filled: true,
                                          fontFamily: AppConst.fontPrimary,
                                          onPressed: () {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              const SnackBar(
                                                content: Text("Password reset link sent!"),
                                              ),
                                            );
                                          },
                                        ),
                                        const SizedBox(height: 12),

                                        // back to login under button
                                        GestureDetector(
                                          onTap: () {
                                            Navigator.of(context).pushAndRemoveUntil(
                                              MaterialPageRoute(builder: (_) => const LoginScreen()),
                                              (route) => false,
                                            );
                                          },
                                          child: const Text(
                                            AppStrings.backToLogin,
                                            style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w400,
                                              fontFamily: AppConst.fontPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // footer with emblem + text
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12, top: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(height: 1.5, color: Colors.white24),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/punjab_emblem.png',
                                width: 60,
                                height: 60,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.eco_outlined,
                                  color: Colors.white70,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    AppStrings.govOf,
                                    style: TextStyle(
                                      color: Color.fromARGB(255, 239, 235, 235),
                                      fontSize: 22,
                                      fontFamily: AppConst.fontPrimary,
                                    ),
                                  ),
                                  Text(
                                    AppStrings.punjab,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w500,
                                      fontFamily: AppConst.fontPrimary,
                                    ),
                                  ),
                                ],
                              )
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// === diagonal band ===
class _TopLeftGapDiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(size.width * 0.89, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width * 0.89, size.height);
    path.lineTo(-20, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// === glass panel box ===
class _GlassPanel extends StatelessWidget {
  final Widget child;
  const _GlassPanel({required this.child});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white24),
          ),
          child: child,
        ),
      ),
    );
  }
}

// === glass textfield ===
class _GlassTextField extends StatelessWidget {
  final String labelText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final IconData? suffixIcon;
  final String? fontFamily;
  final TextEditingController? controller;

  const _GlassTextField({
    required this.labelText,
    this.obscureText = false,
    this.keyboardType,
    this.suffixIcon,
    this.fontFamily,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withOpacity(0.18),
                Colors.white.withOpacity(0.10),
              ],
            ),
            border: Border.all(color: Colors.white.withOpacity(0.35)),
          ),
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            style: TextStyle(color: Colors.white, fontFamily: fontFamily),
            cursorColor: Colors.white70,
            decoration: InputDecoration(
              hintText: labelText,
              hintStyle: TextStyle(color: Colors.white70, fontFamily: fontFamily),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: InputBorder.none,
              suffixIcon: suffixIcon == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: Icon(suffixIcon, size: 18, color: Colors.white),
                    ),
              suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            ),
          ),
        ),
      ),
    );
  }
}

// === glass button ===
class _GlassButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final bool filled;
  final String? fontFamily;

  const _GlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = true,
    this.fontFamily,
  });

  @override
  State<_GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<_GlassButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 120),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: SizedBox(
          width: double.infinity,
          height: 44,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: const SizedBox.expand(),
                ),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: widget.filled
                          ? [
                              const Color.fromARGB(255, 1, 84, 4).withOpacity(0.20),
                              const Color.fromARGB(255, 1, 56, 17).withOpacity(0.28),
                            ]
                          : [
                              Colors.white.withOpacity(0.10),
                              Colors.white.withOpacity(0.06),
                            ],
                    ),
                    border: Border.all(
                      color: widget.filled
                          ? const Color.fromARGB(255, 238, 239, 238).withOpacity(0.40)
                          : const Color.fromARGB(255, 1, 68, 21).withOpacity(0.65),
                      width: 1.2,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      overlayColor: const Color.fromARGB(255, 27, 27, 27)
                          .withOpacity(0.10),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: widget.onPressed,
                    child: Text(
                      widget.label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        fontFamily: widget.fontFamily,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
