// ignore_for_file: deprecated_member_use, use_build_context_synchronously, unused_element_parameter

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:provider/provider.dart';

import 'package:image_duplication_mobile_ui/state_management/user_provider.dart';
import 'package:image_duplication_mobile_ui/auth/auth_service.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';
import '../utils/constants.dart';
import '../utils/strings.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _loading = false;
  final _auth = AuthService();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login(BuildContext context) async {
    final identifier = _email.text.trim();
    final password = _password.text;

    if (identifier.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter both email and password.')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      // DEBUG: log outgoing attempt (masking password)
      debugPrint('[LOGIN] Attempting login for identifier="$identifier"');

      final _ = await _auth.login(identifier, password);

      // DEBUG: log AuthService raw result (whatever it returned)
      debugPrint('[LOGIN] Success. AuthService.login() result: ${_}');

      if (!mounted) return;

      final userProvider = Provider.of<UserProvider>(context, listen: false);

      // DEBUG: provider handoff + navigation target
      debugPrint('[LOGIN] userProvider.login("$identifier", "••••")');

      userProvider.login(identifier, password);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login successful.')),
      );

      // DEBUG: navigation target name
      debugPrint('[LOGIN] Navigating to ${R.home}');
      Navigator.of(context).pushNamedAndRemoveUntil(R.home, (route) => false);
    } on DioException catch (e) {
      // DEBUG: dump detailed Dio exception context
      debugPrint('================ [LOGIN] DIO EXCEPTION ================');
      debugPrint('[LOGIN] type=${e.type}');
      debugPrint('[LOGIN] message=${e.message}');
      debugPrint('[LOGIN] statusCode=${e.response?.statusCode}');
      debugPrint('[LOGIN] data=${e.response?.data}');
      debugPrint('[LOGIN] headers=${e.response?.headers}');
      debugPrint('[LOGIN] request.method=${e.requestOptions.method}');
      debugPrint('[LOGIN] request.uri=${e.requestOptions.uri}');
      debugPrint('======================================================');

      final code = e.response?.statusCode;
      final serverMsg = e.response?.data is Map
          ? (e.response?.data['detail'] ?? e.response?.data['message'])
          : null;
      final msg = switch (code) {
        400 || 401 => serverMsg?.toString() ?? 'Invalid credentials. Please try again.',
        403 => 'Access denied.',
        404 => 'Login endpoint not found. Check baseUrl and path.',
        500 => 'Server error. Please try again later.',
        _ => 'Login failed. Please retry.',
      };
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      // DEBUG: any other thrown error
      debugPrint('[LOGIN] UNKNOWN ERROR: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Let Scaffold adjust when keyboard opens.
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColours.outerDark,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Stack(
            children: [
              // Background accent band
              Positioned.fill(
                child: ClipPath(
                  clipper: _TopLeftGapDiagonalClipper(),
                  child: const ColoredBox(color: AppColours.accent),
                ),
              ),

              // Content: make it scrollable + keyboard-aware
              LayoutBuilder(
                builder: (context, constraints) {
                  final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
                  final horizontalPad = AppConst.pagePadding.left;
                  return SingleChildScrollView(
                    padding: EdgeInsets.only(
                      left: horizontalPad,
                      right: horizontalPad,
                      // Ensure we never overflow at the bottom; leave room for keyboard if open
                      bottom: math.max(16, viewInsets + 12),
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 18),

                          // Top row: logo + title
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

                          // Form block
                          const SizedBox(height: 12),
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

                                _GlassTextField(
                                  labelText: 'Email',
                                  keyboardType: TextInputType.emailAddress,
                                  suffixIcon: Icons.person_outline,
                                  controller: _email,
                                ),
                                const SizedBox(height: 14),

                                _GlassTextField(
                                  labelText: 'Password',
                                  obscureText: true,
                                  suffixIcon: Icons.lock_outline,
                                  controller: _password,
                                ),

                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => Navigator.of(context).pushNamed(R.forget),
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
                                _GlassButton(
                                  label: _loading ? 'Signing in…' : AppStrings.login,
                                  onPressed: _loading ? null : () => _login(context),
                                  filled: true,
                                  isBusy: _loading,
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

                                _GlassButton(
                                  label: AppStrings.needSignUp,
                                  filled: false,
                                  onPressed: () => Navigator.of(context).pushNamed(R.signup),
                                ),
                              ],
                            ),
                          ),

                          // Footer (kept small to avoid overflow on short screens)
                          const SizedBox(height: 20),
                          Center(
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
                                        width: 54, // slightly reduced
                                        height: 54,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => const Icon(
                                          Icons.eco_outlined,
                                          color: Colors.white70,
                                          size: 28,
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
                                              fontSize: 20,
                                              fontFamily: AppConst.fontPrimary,
                                            ),
                                          ),
                                          Text(
                                            AppStrings.punjab,
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 20,
                                              fontWeight: FontWeight.w500,
                                              fontFamily: AppConst.fontPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogoBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    // Slightly smaller to help on tiny screens
    final double targetH = h < 650 ? 95 : 140;
    final double targetW = h < 650 ? 85 : 120;

    return Image.asset(
      'assets/logo.png',
      width: targetW,
      height: targetH,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.image_outlined,
        color: Colors.white70,
        size: 24,
      ),
    );
  }
}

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

/// ====================== GLASS TEXT FIELD (ClipRect + BackdropFilter) ===========================
class _GlassTextField extends StatefulWidget {
  final String labelText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final IconData? suffixIcon;
  final TextEditingController? controller;

  const _GlassTextField({
    required this.labelText,
    this.obscureText = false,
    this.keyboardType,
    this.suffixIcon,
    this.controller,
  });

  @override
  State<_GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends State<_GlassTextField> {
  late bool _obscure;

  @override
  void initState() {
    super.initState();
    _obscure = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppConst.brField),
      child: ClipRect( // important for stable blur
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
              controller: widget.controller,
              obscureText: _obscure,
              keyboardType: widget.keyboardType,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: AppConst.fontPrimary,
              ),
              cursorColor: Colors.white70,
              decoration: InputDecoration(
                hintText: widget.labelText,
                hintStyle: const TextStyle(
                  color: Colors.white70,
                  fontFamily: AppConst.fontPrimary,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: InputBorder.none,
                suffixIcon: widget.obscureText
                    ? IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility_off : Icons.visibility,
                          color: Colors.white,
                          size: 18,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      )
                    : (widget.suffixIcon == null
                        ? null
                        : Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: Icon(widget.suffixIcon, size: 18, color: Colors.white),
                          )),
                suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
/// =================================================================================================

class _GlassButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final bool isBusy;

  const _GlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = true,
    this.isBusy = false,
  });

  @override
  State<_GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<_GlassButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final canTap = widget.onPressed != null && !widget.isBusy;

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 120),
      child: GestureDetector(
        onTapDown: (_) { if (canTap) setState(() => _pressed = true); },
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: SizedBox(
          width: double.infinity,
          height: AppConst.btnHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppConst.brField),
            child: Stack(
              children: [
                ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: const SizedBox.expand(),
                  ),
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
                  child: IgnorePointer(
                    ignoring: true,
                    child: Center(
                      child: widget.isBusy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(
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
                    onPressed: canTap ? widget.onPressed : null,
                    child: const SizedBox.shrink(),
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
