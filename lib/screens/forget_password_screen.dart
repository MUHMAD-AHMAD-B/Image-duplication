// ignore_for_file: deprecated_member_use, unused_element_parameter, use_build_context_synchronously

import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:image_duplication_mobile_ui/state_management/forget_password_provider.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/constants.dart';
import 'package:image_duplication_mobile_ui/utils/strings.dart';
import 'login_screen.dart';

class ForgetPasswordScreen extends StatelessWidget {
  const ForgetPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ForgetPasswordProvider(),
      child: const _ForgetPasswordView(),
    );
  }
}

class _ForgetPasswordView extends StatefulWidget {
  const _ForgetPasswordView({super.key});

  @override
  State<_ForgetPasswordView> createState() => _ForgetPasswordViewState();
}

class _ForgetPasswordViewState extends State<_ForgetPasswordView> {
  final _emailCtrl = TextEditingController();
  final _otpCtrls = List.generate(6, (_) => TextEditingController());
  final _newPwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();

  // --- De-dupe SnackBars so "OTP sent" or errors don't repeat on rebuilds ---
  String? _shownMsg;
  String? _shownErr;

  @override
  void dispose() {
    _emailCtrl.dispose();
    for (final c in _otpCtrls) {
      c.dispose();
    }
    _newPwCtrl.dispose();
    _confirmPwCtrl.dispose();
    super.dispose();
  }

  void _snack(BuildContext ctx, String msg) {
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
  }

  bool get _emailValid => _isValidEmail(_emailCtrl.text.trim());

  bool get _otpComplete => _otpCtrls.every((c) => c.text.trim().length == 1);

  bool get _pwPolicyOk => _isValidPassword(_newPwCtrl.text);

  bool get _pwMatchOk =>
      _newPwCtrl.text.isNotEmpty &&
      _confirmPwCtrl.text.isNotEmpty &&
      _newPwCtrl.text == _confirmPwCtrl.text;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final fp = context.watch<ForgetPasswordProvider>();

    // Show messages/errors only when they CHANGE (prevents repeats).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final msg = fp.lastMessage;
      final err = fp.lastError;

      if (err != null && err.isNotEmpty && err != _shownErr) {
        _shownErr = err;
        _snack(context, err);
      } else if (msg != null && msg.isNotEmpty && msg != _shownMsg) {
        _shownMsg = msg;
        _snack(context, msg);
      }
    });

    return Stack(
      children: [
        Scaffold(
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
                      clipper: _TopLeftGapDiagonalClipper(),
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
                                        child: AnimatedSwitcher(
                                          duration: const Duration(milliseconds: 250),
                                          child: _buildStageContent(context, fp),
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
        ),

        // loading overlay
        if (fp.busy)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !fp.busy,
              child: Container(
                color: Colors.black.withOpacity(0.35),
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStageContent(BuildContext context, ForgetPasswordProvider fp) {
    switch (fp.stage) {
      case FPStage.email:
        return _EmailStage(
          key: const ValueKey('email-stage'),
          emailCtrl: _emailCtrl,
          emailValid: _emailValid,
          onSendOtp: _emailValid ? () => fp.requestOtp(_emailCtrl.text.trim()) : null,
          onBackToLogin: () {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          },
        );

      case FPStage.otp:
        return _OtpStage(
          key: const ValueKey('otp-stage'),
          ctrls: _otpCtrls,
          secondsLeft: fp.secondsLeft,
          otpComplete: _otpComplete,
          onVerify: _otpComplete
              ? () {
                  final otp = _otpCtrls.map((c) => c.text.trim()).join();
                  fp.verifyOtp(_emailCtrl.text.trim(), otp);
                }
              : null,
          onResend: fp.secondsLeft == 0 ? () => fp.resendOtp(_emailCtrl.text.trim()) : null,
          onBack: () => fp.backToEmail(),
        );

      case FPStage.reset:
        final canSubmit = _pwPolicyOk && _pwMatchOk && !fp.busy;
        return _ResetStage(
          key: const ValueKey('reset-stage'),
          newPwCtrl: _newPwCtrl,
          confirmPwCtrl: _confirmPwCtrl,
          pwPolicyOk: _pwPolicyOk,
          pwMatchOk: _pwMatchOk,
          onChangePassword: canSubmit
              ? () async {
                  await fp.resetPassword(_newPwCtrl.text, _confirmPwCtrl.text);
                  if (fp.lastMessage == "Password changed successfully." && context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                }
              : null,
        );
    }
  }

  // ================= validators (same rules as Signup) =================
  bool _isValidEmail(String email) {
    final regex = RegExp(r'^[\w\.\-+]+@([\w\-]+\.)+[A-Za-z]{2,}$');
    return regex.hasMatch(email);
  }

  bool _isValidPassword(String password) {
    final regex = RegExp(
      r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$',
    );
    return regex.hasMatch(password);
  }
}

// ==================== STAGES ====================

class _EmailStage extends StatefulWidget {
  final TextEditingController emailCtrl;
  final bool emailValid;
  final VoidCallback? onSendOtp;
  final VoidCallback onBackToLogin;

  const _EmailStage({
    super.key,
    required this.emailCtrl,
    required this.emailValid,
    required this.onSendOtp,
    required this.onBackToLogin,
  });

  @override
  State<_EmailStage> createState() => _EmailStageState();
}

class _EmailStageState extends State<_EmailStage> {
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _focus = FocusNode()..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showHint =
        _focus.hasFocus || widget.emailCtrl.text.trim().isNotEmpty;

    return Column(
      key: widget.key,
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

        // Email with suffix tick
        _GlassTextField(
          labelText: AppStrings.emailHint,
          keyboardType: TextInputType.emailAddress,
          fontFamily: AppConst.fontPrimary,
          controller: widget.emailCtrl,
          focusNode: _focus,
          onChanged: (_) => setState(() {}),
          trailing: Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Icon(
              widget.emailValid ? Icons.check_circle : Icons.mail_outline,
              size: 18,
              color: widget.emailValid ? Colors.greenAccent : Colors.white,
            ),
          ),
        ),
        if (showHint) const SizedBox(height: 8),
        if (showHint) _EmailHint(isValid: widget.emailValid),

        const SizedBox(height: 14),

        _GlassButton(
          label: "Send OTP",
          filled: true,
          enabled: widget.emailValid,
          onPressed: widget.onSendOtp,
        ),
        const SizedBox(height: 12),

        GestureDetector(
          onTap: widget.onBackToLogin,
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
    );
  }
}

class _EmailHint extends StatelessWidget {
  final bool isValid;
  const _EmailHint({required this.isValid});

  @override
  Widget build(BuildContext context) {
    return _ChecklistRow(
      text: 'Valid email format (name@domain.tld)',
      ok: isValid,
    );
  }
}

class _OtpStage extends StatefulWidget {
  final List<TextEditingController> ctrls;
  final int secondsLeft;
  final bool otpComplete;
  final VoidCallback? onVerify;
  final VoidCallback? onResend;
  final VoidCallback onBack;

  const _OtpStage({
    super.key,
    required this.ctrls,
    required this.secondsLeft,
    required this.otpComplete,
    required this.onVerify,
    required this.onResend,
    required this.onBack,
  });

  @override
  State<_OtpStage> createState() => _OtpStageState();
}

class _OtpStageState extends State<_OtpStage> {
  late final List<FocusNode> _nodes;

  @override
  void initState() {
    super.initState();
    _nodes = List.generate(6, (_) => FocusNode());
  }

  @override
  void dispose() {
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _onChanged(int index, String value) {
    if (value.length == 1 && index < 5) {
      _nodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _nodes[index - 1].requestFocus();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final otpFilled = widget.ctrls.every((c) => c.text.trim().length == 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Text(
          "Enter the 6-digit OTP sent to your email.",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            height: 1.3,
            fontFamily: AppConst.fontPrimary,
          ),
        ),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(6, (i) {
            final filled = widget.ctrls[i].text.trim().isNotEmpty;
            return _OtpBox(
              controller: widget.ctrls[i],
              focusNode: _nodes[i],
              filled: filled,
              onChanged: (v) => _onChanged(i, v),
            );
          }),
        ),
        const SizedBox(height: 10),
        _ChecklistRow(text: '6 digits entered', ok: otpFilled),

        const SizedBox(height: 12),

        _GlassButton(
          label: "Verify OTP",
          filled: true,
          enabled: widget.otpComplete,
          onPressed: widget.onVerify,
        ),
        const SizedBox(height: 8),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: widget.secondsLeft == 0 ? widget.onResend : null,
              child: Text(
                widget.secondsLeft == 0
                    ? "Resend OTP"
                    : "Resend in ${widget.secondsLeft}s",
                style: const TextStyle(
                  color: Colors.white70,
                  fontFamily: AppConst.fontPrimary,
                ),
              ),
            ),
            TextButton(
              onPressed: widget.onBack,
              child: const Text(
                "Go Back",
                style: TextStyle(
                  color: Colors.white70,
                  fontFamily: AppConst.fontPrimary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ResetStage extends StatefulWidget {
  final TextEditingController newPwCtrl;
  final TextEditingController confirmPwCtrl;
  final bool pwPolicyOk;
  final bool pwMatchOk;
  final VoidCallback? onChangePassword;

  const _ResetStage({
    super.key,
    required this.newPwCtrl,
    required this.confirmPwCtrl,
    required this.pwPolicyOk,
    required this.pwMatchOk,
    required this.onChangePassword,
  });

  @override
  State<_ResetStage> createState() => _ResetStageState();
}

class _ResetStageState extends State<_ResetStage> {
  @override
  Widget build(BuildContext context) {
    final canSubmit = widget.pwPolicyOk && widget.pwMatchOk;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Text(
          "Create your new password.",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            height: 1.3,
            fontFamily: AppConst.fontPrimary,
          ),
        ),
        const SizedBox(height: 16),

        _PasswordField(
          controller: widget.newPwCtrl,
          labelText: "New Password",
          showPolicyHint: true,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 12),

        _PasswordField(
          controller: widget.confirmPwCtrl,
          labelText: "Confirm Password",
          showPolicyHint: false,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 8),

        _ChecklistRow(text: 'Passwords match', ok: widget.pwMatchOk),

        const SizedBox(height: 14),

        _GlassButton(
          label: "Change Password",
          filled: true,
          enabled: canSubmit,
          onPressed: widget.onChangePassword,
        ),
      ],
    );
  }
}

// ==================== helpers / widgets ====================

class _ChecklistRow extends StatelessWidget {
  final String text;
  final bool ok;
  const _ChecklistRow({required this.text, required this.ok});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(ok ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 14, color: ok ? Colors.greenAccent : Colors.white54),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: ok ? Colors.greenAccent : Colors.white70,
              fontSize: 12,
              fontFamily: AppConst.fontPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final bool filled;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 38,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withOpacity(0.18),
                  Colors.white.withOpacity(0.10),
                ],
              ),
              border: Border.all(
                color: filled ? Colors.greenAccent : Colors.white.withOpacity(0.35),
                width: filled ? 1.4 : 1.0,
              ),
            ),
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              maxLength: 1,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: AppConst.fontPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
              cursorColor: Colors.white70,
              decoration: const InputDecoration(
                counterText: '',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
              onChanged: onChanged,
            ),
          ),
        ),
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

class _GlassTextField extends StatelessWidget {
  final String labelText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? fontFamily;
  final TextEditingController? controller;
  final Widget? trailing;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;

  const _GlassTextField({
    required this.labelText,
    this.obscureText = false,
    this.keyboardType,
    this.fontFamily,
    this.controller,
    this.trailing,
    this.focusNode,
    this.onChanged,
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
            focusNode: focusNode,
            onChanged: onChanged,
            obscureText: obscureText,
            keyboardType: keyboardType,
            style: TextStyle(color: Colors.white, fontFamily: fontFamily),
            cursorColor: Colors.white70,
            decoration: InputDecoration(
              hintText: labelText,
              hintStyle: TextStyle(color: Colors.white70, fontFamily: fontFamily),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              border: InputBorder.none,
              suffixIcon: trailing,
              suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            ),
          ),
        ),
      ),
    );
  }
}

/// Password field with inline policy hint (ported from Signup look-and-feel)
class _PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String labelText;
  final bool showPolicyHint;
  final VoidCallback? onChanged;

  const _PasswordField({
    required this.controller,
    required this.labelText,
    this.showPolicyHint = false,
    this.onChanged,
  });

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  bool get _hasUpper   => RegExp(r'[A-Z]').hasMatch(widget.controller.text);
  bool get _hasLower   => RegExp(r'[a-z]').hasMatch(widget.controller.text);
  bool get _hasNumber  => RegExp(r'\d').hasMatch(widget.controller.text);
  bool get _hasSpecial => RegExp(r'[@$!%*?&]').hasMatch(widget.controller.text);
  bool get _hasMinLen  => widget.controller.text.length >= 8;

  @override
  Widget build(BuildContext context) {
    final showHint = widget.showPolicyHint &&
        (_focusNode.hasFocus || widget.controller.text.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.white.withOpacity(0.18), Colors.white.withOpacity(0.10)],
                ),
                border: Border.all(color: Colors.white.withOpacity(0.35)),
              ),
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                obscureText: _obscure,
                keyboardType: TextInputType.visiblePassword,
                style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
                cursorColor: Colors.white70,
                onChanged: (_) {
                  setState(() {});
                  widget.onChanged?.call();
                },
                decoration: InputDecoration(
                  hintText: widget.labelText,
                  hintStyle: const TextStyle(color: Colors.white70, fontFamily: AppConst.fontPrimary),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: InputBorder.none,
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility,
                        color: Colors.white, size: 18),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                ),
              ),
            ),
          ),
        ),
        if (showHint) const SizedBox(height: 8),
        if (showHint)
          _PasswordPolicyHint(
            hasUpper: _hasUpper,
            hasLower: _hasLower,
            hasNumber: _hasNumber,
            hasSpecial: _hasSpecial,
            hasMinLen: _hasMinLen,
          ),
      ],
    );
  }
}

class _PasswordPolicyHint extends StatelessWidget {
  final bool hasUpper;
  final bool hasLower;
  final bool hasNumber;
  final bool hasSpecial;
  final bool hasMinLen;

  const _PasswordPolicyHint({
    required this.hasUpper,
    required this.hasLower,
    required this.hasNumber,
    required this.hasSpecial,
    required this.hasMinLen,
  });

  Widget _row(String text, bool ok) {
    return Row(
      children: [
        Icon(ok ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 14, color: ok ? Colors.greenAccent : Colors.white54),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: ok ? Colors.greenAccent : Colors.white70,
              fontSize: 12,
              fontFamily: AppConst.fontPrimary,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppConst.maxFormWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row('At least 8 characters', hasMinLen),
          const SizedBox(height: 4),
          _row('At least 1 uppercase (A–Z)', hasUpper),
          const SizedBox(height: 4),
          _row('At least 1 lowercase (a–z)', hasLower),
          const SizedBox(height: 4),
          _row('At least 1 number (0–9)', hasNumber),
          const SizedBox(height: 4),
          _row('At least 1 special (@\$!%*?&)', hasSpecial),
        ],
      ),
    );
  }
}

class _GlassButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final String? fontFamily;
  final bool enabled;
  final bool isBusy;

  const _GlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.filled = true,
    this.fontFamily,
    this.enabled = true,
    this.isBusy = false,
  });

  @override
  State<_GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<_GlassButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final canTap = widget.onPressed != null && widget.enabled && !widget.isBusy;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 120),
      opacity: widget.enabled ? 1.0 : 0.6,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: GestureDetector(
          onTapDown: (_) {
            if (canTap) setState(() => _pressed = true);
          },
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
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w400,
                                  fontFamily: widget.fontFamily ?? AppConst.fontPrimary,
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
                          borderRadius: BorderRadius.circular(24),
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
      ),
    );
  }
}
