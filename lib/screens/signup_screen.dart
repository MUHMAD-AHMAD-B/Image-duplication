import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import '../utils/constants.dart';
import '../utils/strings.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  // Controllers (optional for wiring later)
  final _firstName = TextEditingController();
  final _lastName  = TextEditingController();
  final _email     = TextEditingController();
  final _school    = TextEditingController();
  final _password  = TextEditingController();
  final _confirm   = TextEditingController();

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _school.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size; // Full screen width and height
    final viewInsets = MediaQuery.of(context).viewInsets.bottom; // keyboard height
    final safeCardWidth = AppConst.clampWidth(size.width);
    final safeCardHeight = AppConst.minScrollBodyHeight(size.height);

    return Scaffold(
      backgroundColor: AppColours.outerDark,
      resizeToAvoidBottomInset: true, // Automatically resize when keyboard shows
      body: SafeArea(
        child: Center(
          child: Container(
            width: size.width, // Full width using MediaQuery
            height: size.height, // Full screen height using MediaQuery
            decoration: BoxDecoration(
              color: AppColours.innerDark,
              borderRadius: BorderRadius.circular(AppConst.brCard),
            ),
            child: const _SignupBody(), // body now scrolls internally
          ),
        ),
      ),
    );
  }
}

class _SignupBody extends StatelessWidget {
  const _SignupBody();

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.of(context).viewPadding.bottom;

    return Stack(
      children: [
        // ===== diagonal green band with top-left gap =====
        ClipPath(
          clipper: _TopLeftGapDiagonalClipper(),
          child: Container(color: AppColours.accent),
        ),

        // ===== content (scrolls if needed) =====
        Positioned.fill(
          child: SingleChildScrollView(
            padding: AppConst.pagePadding.copyWith(
              bottom: 24 + bottomSafe, // ensures footer never overflows
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 8),

                // Header title + emblem
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: Text(
                        AppStrings.accountCreation,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          fontFamily: AppConst.fontPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Image.asset(
                      'assets/punjab_emblem.png',
                      width: 64,
                      height: 54,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.eco_outlined, color: Colors.white70, size: 28),
                    ),
                  ],
                ),

                const SizedBox(height: 30),
                const Text(
                  AppStrings.createPortal,
                  textAlign: TextAlign.left,
                  style: TextStyle(
                    color: Color.fromARGB(255, 239, 238, 238),
                    fontSize: 20,
                    fontFamily: AppConst.fontPrimary,
                  ),
                ),

                const SizedBox(height: 20),
                Container(height: 1.5, color: Colors.white24),
                const SizedBox(height: 20),

                // ===== FORM =====
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppConst.maxFormWidth),
                  child: const Column(
                    children: [
                      _GlassTextField(
                        labelText: AppStrings.firstName,
                        suffixIcon: Icons.account_circle_outlined,
                      ),
                      SizedBox(height: 12),
                      _GlassTextField(
                        labelText: AppStrings.lastName,
                        suffixIcon: Icons.account_circle_outlined,
                      ),
                      SizedBox(height: 12),
                      _GlassTextField(
                        labelText: AppStrings.email,
                        keyboardType: TextInputType.emailAddress,
                        suffixIcon: Icons.mail_outline,
                      ),
                      SizedBox(height: 12),
                      _GlassTextField(
                        labelText: AppStrings.schoolName,
                        suffixIcon: Icons.school_outlined,
                      ),
                      SizedBox(height: 12),
                      _GlassTextField(
                        labelText: AppStrings.createPassword,
                        obscureText: true,
                        suffixIcon: Icons.lock_outline,
                      ),
                      SizedBox(height: 12),
                      _GlassTextField(
                        labelText: AppStrings.confirmPassword,
                        obscureText: true,
                        suffixIcon: Icons.lock_open_outlined,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),
                const _TermsAndAction(),

                // ===== footer link (clean) =====
                const SizedBox(height: 8),
                Container(height: 1, color: Colors.white24),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  child: const Text(
                    AppStrings.needSignIn,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 18,
                      fontWeight: FontWeight.w400,
                      fontFamily: AppConst.fontPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TermsAndAction extends StatefulWidget {
  const _TermsAndAction();

  @override
  State<_TermsAndAction> createState() => _TermsAndActionState();
}

class _TermsAndActionState extends State<_TermsAndAction> {
  bool _agree = false;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppConst.maxFormWidth),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: _agree,
                  activeColor: AppColours.accent,
                  side: const BorderSide(color: Colors.white70),
                  onChanged: (v) => setState(() => _agree = v ?? false),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.terms,
                      style: TextStyle(color: Colors.white, fontSize: 12, fontFamily: AppConst.fontPrimary),
                    ),
                    SizedBox(height: 6),
                    Text(
                      AppStrings.termsNote,
                      style: TextStyle(color: Colors.white54, fontSize: 10, fontFamily: AppConst.fontPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _GlassButton(
            label: AppStrings.createAccount,
            filled: true,
            onPressed: () {
              if (!_agree) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text(AppStrings.acceptTermsSnack)),
                );
                return;
              }
              // TODO: Hook with signup API
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// === diagonal band with top-left gap (independent) ===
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

// === GLASS TEXT FIELD (independent)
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

// === GLASS BUTTON (independent)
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
