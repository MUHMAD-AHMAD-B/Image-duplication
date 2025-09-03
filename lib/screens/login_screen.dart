import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';
import '../utils/constants.dart';
import '../utils/strings.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Controllers for TextFields
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom; // Get the keyboard height
    final safeCardWidth = AppConst.clampWidth(size.width);
    final safeCardHeight = AppConst.minScrollBodyHeight(size.height);

    return Scaffold(
      backgroundColor: AppColours.outerDark,
      resizeToAvoidBottomInset: true, // Automatically resize when keyboard shows
      body: SafeArea(
        child: Stack(
          children: [
            // Background: Diagonal Green Band
            ClipPath(
              clipper: _TopLeftGapDiagonalClipper(),
              child: Container(
                color: AppColours.accent,
                height: size.height, // Ensure the band covers the full height
                width: size.width, // Ensure the band covers the full width
              ),
            ),

            // Foreground: Main Content
            Column(
              children: [
                // Scrollable form content
                Expanded(
                  child: SingleChildScrollView( // Wrap the form in a scroll view
                    padding: EdgeInsets.only(bottom: viewInsets), // Account for the keyboard
                    child: Padding(
                      padding: AppConst.pagePadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 18),

                          // Logo + Title
                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                               _LogoBox(),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  AppStrings.loginTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: AppConst.fontPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // ===== Center Block (Title + Form) =====
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: AppConst.maxFormWidth),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  AppStrings.loginSubtitle,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: AppConst.fontPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(height: 1.5, color: Colors.white24),
                                const SizedBox(height: 18),

                                // Email and Password Fields
                                const _GlassTextField(
                                  labelText: AppStrings.email,
                                  keyboardType: TextInputType.emailAddress,
                                  suffixIcon: Icons.mail_outline,
                                ),
                                const SizedBox(height: 14),

                                const _GlassTextField(
                                  labelText: AppStrings.password,
                                  obscureText: true,
                                  suffixIcon: Icons.lock_outline,
                                ),

                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () {
                                      Navigator.of(context).pushNamed(R.forget);
                                    },
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: Size.zero,
                                    ),
                                    child: const Text(
                                      AppStrings.forgot,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white,
                                        fontFamily: AppConst.fontPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),

                                // Login Button
                                _GlassButton(
                                  label: AppStrings.login, // Added the label
                                  onPressed: () {
                                    // 👉 after login success, go to Home and clear stack
                                    Navigator.of(context).pushNamedAndRemoveUntil(
                                      R.home,
                                      (route) => false,
                                    );
                                  },
                                  filled: true, // primary
                                ),
                                const SizedBox(height: 18),

                                Row(
                                  children: [
                                    Expanded(child: _line()),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 10),
                                      child: Text(
                                        AppStrings.or,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontFamily: AppConst.fontPrimary,
                                        ),
                                      ),
                                    ),
                                    Expanded(child: _line()),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Sign up Button
                                _GlassButton(
                                  label: AppStrings.needSignUp, // Added the label
                                  filled: false, // outlined/secondary
                                  onPressed: () {
                                    // Navigate to Signup Screen
                                    Navigator.of(context).pushNamed(R.signup);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Footer section that stays fixed at the bottom with transparency
                Container(
                  color: Colors.transparent, // Transparent footer
                  padding: const EdgeInsets.all(12),
                  child: Center(
                    child: IntrinsicWidth(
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
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.eco_outlined, color: Colors.white70, size: 32),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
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
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final double targetH = h < 650 ? 110 : 150;
    final double targetW = h < 650 ? 95 : 130;

    return Image.asset(
      'assets/logo.png',
      width: targetW,
      height: targetH,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.image_outlined,
        color: Colors.white70,
        size: 10,
      ),
    );
  }
}

// === Diagonal Green Band with Top-Left Gap ===
class _TopLeftGapDiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(size.width * 0.89, 0);  // Start point for diagonal line
    path.lineTo(size.width, 0);          // Horizontal line
    path.lineTo(size.width * 0.89, size.height); // Diagonal line to bottom right
    path.lineTo(-20, size.height);       // Vertical line to bottom left
    path.close();                        // Close the path

    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// === GLASS TEXT FIELD (Independent) ===
class _GlassTextField extends StatelessWidget {
  final String labelText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final IconData? suffixIcon;

  const _GlassTextField({
    required this.labelText,
    this.obscureText = false,
    this.keyboardType,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConst.brField),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConst.brField),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withOpacity(0.18),
                Colors.white.withOpacity(0.10),
              ],
            ),
            border: Border.all(color: Colors.white.withOpacity(0.35)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: TextField(
            obscureText: obscureText,
            keyboardType: keyboardType,
            style: const TextStyle(
              color: Colors.white,
              fontFamily: AppConst.fontPrimary,
            ),
            cursorColor: Colors.white70,
            decoration: InputDecoration(
              hintText: labelText,
              hintStyle: const TextStyle(
                color: Colors.white70,
                fontFamily: AppConst.fontPrimary,
              ),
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

// === GLASS BUTTON (Independent) ===
class _GlassButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  const _GlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = true,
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
          height: AppConst.btnHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppConst.brField),
            child: Stack(
              children: [
                BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: const SizedBox.expand(),
                ),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppConst.brField),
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
                        borderRadius: BorderRadius.circular(AppConst.brField),
                      ),
                      overlayColor: const Color.fromARGB(255, 27, 27, 27).withOpacity(0.10),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: widget.onPressed,
                    child: const SizedBox.shrink(),
                  ),
                ),
                Positioned.fill(
                  child: Center(
                    child: Text(
                      widget.label,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        fontFamily: AppConst.fontPrimary,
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

Widget _line() => Container(height: 2, color: const Color.fromARGB(255, 244, 244, 244));
