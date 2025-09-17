// lib/screens/change_password_screen.dart
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/api_result.dart';
import '../state_management/user_provider.dart';
import '../utils/colours.dart';
import '../utils/constants.dart';
import '../utils/strings.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _showOld = false;
  bool _showNew = false;
  bool _showConfirm = false;
  bool _submitting = false;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleChangePassword() async {
    if (_submitting) return;

    final oldPw = _oldCtrl.text.trim();
    final newPw = _newCtrl.text.trim();
    final confirmPw = _confirmCtrl.text.trim();

    String? error;

    // 🔒 Your validation block (kept exactly as requested)
    if (oldPw.isEmpty || newPw.isEmpty || confirmPw.isEmpty) {
      error = "Please fill all fields.";
    } else if (newPw.length < 8) {
      error = "New password must be at least 8 characters.";
    } else if (!RegExp(r'(?=.*[A-Za-z])(?=.*\d)').hasMatch(newPw)) {
      error = "Use letters & at least one number in the new password.";
    } else if (newPw != confirmPw) {
      error = "New and confirm password do not match.";
    } else if (newPw == oldPw) {
      error = "New password must be different from old password.";
    }

    if (error != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    // 👇 Fetch email automatically from UserProvider
    final userEmail = context.read<UserProvider>().email;
    if (userEmail == null || userEmail.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User email not found. Please login again.")),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final api = context.read<ApiClient>();

      // Prefer using ApiClient.changePassword(...) if you added it.
      final res = await api.changePassword(
        email: userEmail,
        oldPassword: oldPw,
        newPassword: newPw,
      );

      if (!mounted) return;

      if (res is ApiOk) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Password changed successfully.")),
        );
        Navigator.of(context).pop();
      } else if (res is ApiErr) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.message ?? "Failed to change password.")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Unexpected response.")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColours.outerDark,
      body: SafeArea(
        child: Center(
          child: Container(
            width: size.width,
            height: size.height,
            decoration: BoxDecoration(
              color: AppColours.innerDark,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Stack(
              children: [
                ClipPath(
                  clipper: _TopLeftGapDiagonalClipperCP(),
                  child: Container(color: AppColours.accent),
                ),
                Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Top-left logo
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

                              // Title
                              const Text(
                                "Change Password",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  fontFamily: AppConst.fontPrimary,
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Glass panel
                              Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 300),
                                  child: _GlassPanelCP(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        const Text(
                                          "Set a strong password containing letters, numbers, and at least 8 characters.",
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            height: 1.3,
                                            fontFamily: AppConst.fontPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 16),

                                        _GlassTextFieldCP(
                                          labelText: "Old Password",
                                          obscureText: !_showOld,
                                          keyboardType: TextInputType.visiblePassword,
                                          suffixIcon: _showOld ? Icons.visibility : Icons.visibility_off,
                                          onSuffixTap: () => setState(() => _showOld = !_showOld),
                                          fontFamily: AppConst.fontPrimary,
                                          controller: _oldCtrl,
                                        ),
                                        const SizedBox(height: 12),

                                        _GlassTextFieldCP(
                                          labelText: "New Password",
                                          obscureText: !_showNew,
                                          keyboardType: TextInputType.visiblePassword,
                                          suffixIcon: _showNew ? Icons.visibility : Icons.visibility_off,
                                          onSuffixTap: () => setState(() => _showNew = !_showNew),
                                          fontFamily: AppConst.fontPrimary,
                                          controller: _newCtrl,
                                        ),
                                        const SizedBox(height: 12),

                                        _GlassTextFieldCP(
                                          labelText: "Confirm New Password",
                                          obscureText: !_showConfirm,
                                          keyboardType: TextInputType.visiblePassword,
                                          suffixIcon: _showConfirm ? Icons.visibility : Icons.visibility_off,
                                          onSuffixTap: () => setState(() => _showConfirm = !_showConfirm),
                                          fontFamily: AppConst.fontPrimary,
                                          controller: _confirmCtrl,
                                        ),
                                        const SizedBox(height: 14),

                                        _GlassButtonCP(
                                          label: _submitting ? "Please wait..." : "Change Password",
                                          filled: true,
                                          fontFamily: AppConst.fontPrimary,
                                          onPressed: _submitting ? () {} : _handleChangePassword,
                                        ),
                                        const SizedBox(height: 12),

                                        GestureDetector(
                                          onTap: _submitting ? null : () => Navigator.of(context).pop(),
                                          child: Text(
                                            "Back",
                                            style: TextStyle(
                                              color: _submitting ? Colors.white24 : Colors.white70,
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

                    // Footer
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
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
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

// ===== Helpers (same style you used) =====

class _TopLeftGapDiagonalClipperCP extends CustomClipper<Path> {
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

class _GlassPanelCP extends StatelessWidget {
  final Widget child;
  const _GlassPanelCP({required this.child});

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

class _GlassTextFieldCP extends StatelessWidget {
  final String labelText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final IconData? suffixIcon;
  final String? fontFamily;
  final TextEditingController? controller;
  final VoidCallback? onSuffixTap;

  const _GlassTextFieldCP({
    required this.labelText,
    this.obscureText = false,
    this.keyboardType,
    this.suffixIcon,
    this.fontFamily,
    this.controller,
    this.onSuffixTap,
  });

  @override
  Widget build(BuildContext context) {
    final suffix = suffixIcon == null
        ? null
        : InkWell(
            onTap: onSuffixTap,
            child: Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: Icon(suffixIcon, size: 18, color: Colors.white),
            ),
          );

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
              suffixIcon: suffix,
              suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassButtonCP extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  final bool filled;
  final String? fontFamily;

  const _GlassButtonCP({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = true,
    this.fontFamily,
  });

  @override
  State<_GlassButtonCP> createState() => _GlassButtonCPState();
}

class _GlassButtonCPState extends State<_GlassButtonCP> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 120),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp:   (_) => setState(() => _pressed = false),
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
                      overlayColor: const Color.fromARGB(255, 27, 27, 27).withOpacity(0.10),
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
