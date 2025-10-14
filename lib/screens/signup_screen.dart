// lib/screens/signup_screen.dart
// ignore_for_file: deprecated_member_use, use_build_context_synchronously, unused_element_parameter, unused_local_variable

import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:image_duplication_mobile_ui/state_management/user_provider.dart';
import 'package:image_duplication_mobile_ui/api/api_result.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import '../utils/constants.dart';
import '../utils/strings.dart';
import 'login_screen.dart';

import '../api/api_client.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  // Controllers for text fields
  final _firstName = TextEditingController();
  final _lastName  = TextEditingController();
  final _email     = TextEditingController();
  final _password  = TextEditingController();
  final _confirm   = TextEditingController();

  // Local UI state
  bool _submitting = false;
  bool _agree = false;

  // School dropdown state
  bool _schoolsLoading = false;
  String? _schoolsError;
  List<_School> _schools = [];
  _School? _selectedSchool;

  // Single API client instance (for signup + lists)
  final _api = ApiClient();

  @override
  void initState() {
    super.initState();
    // Preload schools so the dropdown opens with items immediately
    _fetchSchools(force: true);
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  // ================= Schools fetch =================
  Future<void> _fetchSchools({bool force = false}) async {
    if (_schoolsLoading) return;
    if (!force && _schools.isNotEmpty) return;

    setState(() {
      _schoolsLoading = true;
      _schoolsError = null;
    });

    try {
      final result = await _api.getSchools();

      if (result case ApiOk(data: final body)) {
        // API may return {success,message,data:[...]} or a raw list
        final dynamic listCandidate =
            (body is Map && body['data'] is List) ? body['data'] : body;

        final List<_School> parsed = switch (listCandidate) {
          List list => list
              .map(_School.fromDynamic)
              .where((s) => s != null)
              .map((s) => s as _School)
              .toList(),
          _ => <_School>[],
        };

        if (parsed.isEmpty) {
          throw Exception('No schools returned from server.');
        }

        setState(() {
          _schools = parsed;
          if (_selectedSchool != null) {
            final match = _schools.where((s) => s.id == _selectedSchool!.id).toList();
            _selectedSchool = match.isNotEmpty ? match.first : null;
          }
        });
      } else if (result case ApiErr(message: final msg)) {
        throw Exception(msg);
      }
    } catch (e) {
      setState(() {
        _schoolsError = e.toString();
      });
    } finally {
      if (mounted) setState(() => _schoolsLoading = false);
    }
  }

  // ================= Signup submit =================
  Future<void> _onSubmit(BuildContext context) async {
    if (!_agree) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.acceptTermsSnack)),
      );
      return;
    }

    final first  = _firstName.text.trim();
    final last   = _lastName.text.trim();
    final mail   = _email.text.trim();
    final pass   = _password.text;
    final conf   = _confirm.text;

    // Required fields
    if (first.isEmpty ||
        last.isEmpty ||
        mail.isEmpty ||
        pass.isEmpty ||
        conf.isEmpty ||
        _selectedSchool == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields and select a school.')),
      );
      return;
    }

    // Email format
    if (!isValidEmail(mail)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address.')),
      );
      return;
    }

    // Password policy
    if (!isValidPassword(pass)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Password must be at least 8 characters with 1 uppercase, 1 lowercase, 1 number, and 1 special character.',
          ),
        ),
      );
      return;
    }

    // Confirm password
    if (pass != conf) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match.')),
      );
      return;
    }

    setState(() => _submitting = true);

    // ====== SignUp Request to Backend ======
    // IMPORTANT: send the SCHOOL ID (int) to match the API.
    final result = await _api.registerUser(
      firstName: first,
      lastName:  last,
      email:     mail,
      schoolId:  _selectedSchool!.id, // <-- send integer ID
      password:  pass,
    );

    setState(() => _submitting = false);

    switch (result) {
      case ApiOk(data: final data):
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created.')),
        );

        // Optionally log in after sign up
        final userProvider = Provider.of<UserProvider>(context, listen: false);
        await userProvider.login(mail, pass);

        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
        break;

      case ApiErr(message: final msg):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
        break;
    }
  }

  // ================= Validators =================
  bool isValidEmail(String email) {
    final regex = RegExp(r'^[\w\.\-+]+@([\w\-]+\.)+[A-Za-z]{2,}$');
    return regex.hasMatch(email);
  }

  bool isValidPassword(String password) {
    final regex = RegExp(
      r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$',
    );
    return regex.hasMatch(password);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColours.outerDark,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: Container(
            width: size.width,
            height: size.height,
            decoration: BoxDecoration(
              color: AppColours.innerDark,
              borderRadius: BorderRadius.circular(AppConst.brCard),
            ),
            child: _SignupBody(
              firstName: _firstName,
              lastName:  _lastName,
              email:     _email,
              password:  _password,
              confirm:   _confirm,
              agree:     _agree,
              onAgreeChanged: (v) => setState(() => _agree = v),
              submitting: _submitting,
              onSubmit:   () => _onSubmit(context),

              // dropdown props
              schools: _schools,
              schoolsLoading: _schoolsLoading,
              schoolsError: _schoolsError,
              selectedSchool: _selectedSchool,
              onSchoolTapToLoad: () => _fetchSchools(force: true), // still available for Retry
              onRetryLoadSchools: () => _fetchSchools(force: true),
              onSchoolChanged: (s) => setState(() => _selectedSchool = s),
            ),
          ),
        ),
      ),
    );
  }
}

// ====== Internal model for school list ======
class _School {
  final int id;     // integer id for API
  final String name;

  _School({required this.id, required this.name});

  static _School? fromDynamic(dynamic x) {
    try {
      if (x is Map) {
        final m = Map<String, dynamic>.from(x);
        // prefer 'id' (int) and 'name' from your API
        final idVal = m['id'] ?? m['pk'] ?? m['value'];
        final nameVal = m['name'] ?? m['label'] ?? m['title'] ?? m['school_name'];
        if (idVal == null || nameVal == null) return null;

        // ensure int id
        final int parsedId = (idVal is int)
            ? idVal
            : int.tryParse(idVal.toString()) ?? -1;
        if (parsedId < 0) return null;

        return _School(id: parsedId, name: nameVal.toString());
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  String toString() => name;
}

// ====== BODY ======
class _SignupBody extends StatelessWidget {
  final TextEditingController firstName;
  final TextEditingController lastName;
  final TextEditingController email;
  final TextEditingController password;
  final TextEditingController confirm;
  final bool agree;
  final ValueChanged<bool> onAgreeChanged;
  final bool submitting;
  final VoidCallback onSubmit;

  // dropdown props
  final List<_School> schools;
  final bool schoolsLoading;
  final String? schoolsError;
  final _School? selectedSchool;
  final VoidCallback onSchoolTapToLoad;
  final VoidCallback onRetryLoadSchools;
  final ValueChanged<_School?> onSchoolChanged;

  const _SignupBody({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.password,
    required this.confirm,
    required this.agree,
    required this.onAgreeChanged,
    required this.submitting,
    required this.onSubmit,
    required this.schools,
    required this.schoolsLoading,
    required this.schoolsError,
    required this.selectedSchool,
    required this.onSchoolTapToLoad,
    required this.onRetryLoadSchools,
    required this.onSchoolChanged,
  });

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.of(context).viewPadding.bottom;

    return Stack(
      children: [
        ClipPath(
          clipper: _TopLeftGapDiagonalClipper(),
          child: Container(color: AppColours.accent),
        ),

        Positioned.fill(
          child: SingleChildScrollView(
            padding: AppConst.pagePadding.copyWith(bottom: 24 + bottomSafe),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 8),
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

                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppConst.maxFormWidth),
                  child: Column(
                    children: [
                      _GlassTextField(
                        controller: firstName,
                        labelText: AppStrings.firstName,
                        suffixIcon: Icons.account_circle_outlined,
                      ),
                      const SizedBox(height: 12),
                      _GlassTextField(
                        controller: lastName,
                        labelText: AppStrings.lastName,
                        suffixIcon: Icons.account_circle_outlined,
                      ),
                      const SizedBox(height: 12),
                      _GlassTextField(
                        controller: email,
                        labelText: AppStrings.email,
                        keyboardType: TextInputType.emailAddress,
                        suffixIcon: Icons.mail_outline,
                      ),
                      const SizedBox(height: 12),

                      // ======== School dropdown (glassy) ========
                      _GlassDropdown<_School>(
                        labelText: AppStrings.schoolName,
                        value: selectedSchool,
                        isLoading: schoolsLoading,
                        errorText: schoolsError,
                        items: schools,
                        getLabel: (s) => s?.name ?? '',
                        onTapToLoad: onSchoolTapToLoad,     // used by Retry button only
                        onRetry: onRetryLoadSchools,
                        onChanged: onSchoolChanged,
                      ),
                      const SizedBox(height: 12),

                      _PasswordField(
                        controller: password,
                        labelText: AppStrings.createPassword,
                        showPolicyHint: true,
                      ),
                      const SizedBox(height: 12),

                      _PasswordField(
                        controller: confirm,
                        labelText: AppStrings.confirmPassword,
                        showPolicyHint: false,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                _TermsAndAction(
                  agree: agree,
                  onAgreeChanged: onAgreeChanged,
                  submitting: submitting,
                  onSubmit: onSubmit,
                ),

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

class _TermsAndAction extends StatelessWidget {
  final bool agree;
  final ValueChanged<bool> onAgreeChanged;
  final bool submitting;
  final VoidCallback onSubmit;

  const _TermsAndAction({
    required this.agree,
    required this.onAgreeChanged,
    required this.submitting,
    required this.onSubmit,
  });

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
                  value: agree,
                  activeColor: AppColours.accent,
                  side: const BorderSide(color: Colors.white70),
                  onChanged: (v) => onAgreeChanged(v ?? false),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.terms,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontFamily: AppConst.fontPrimary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      AppStrings.termsNote,
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 10,
                        fontFamily: AppConst.fontPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _GlassButton(
            label: submitting ? 'Creating…' : AppStrings.createAccount,
            filled: true,
            onPressed: submitting ? () {} : onSubmit,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ===== diagonal band with top-left gap =====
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

// ===== Glassy text field =====
class _GlassTextField extends StatelessWidget {
  final TextEditingController controller;
  final String labelText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final IconData? suffixIcon;

  const _GlassTextField({
    required this.controller,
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
              colors: [Colors.white.withOpacity(0.18), Colors.white.withOpacity(0.10)],
            ),
            border: Border.all(color: Colors.white.withOpacity(0.35)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))],
          ),
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
            cursorColor: Colors.white70,
            decoration: InputDecoration(
              hintText: labelText,
              hintStyle: const TextStyle(color: Colors.white70, fontFamily: AppConst.fontPrimary),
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

// ===== Glassy dropdown (with eager load, error, loading) =====
class _GlassDropdown<T> extends StatelessWidget {
  final String labelText;
  final T? value;
  final List<T> items;
  final String? errorText;
  final bool isLoading;
  final String Function(T?) getLabel;
  final VoidCallback onTapToLoad; // used by Retry button
  final VoidCallback onRetry;
  final ValueChanged<T?> onChanged;

  const _GlassDropdown({
    required this.labelText,
    required this.value,
    required this.items,
    required this.errorText,
    required this.isLoading,
    required this.getLabel,
    required this.onTapToLoad,
    required this.onRetry,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppConst.brField.toDouble());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.white.withOpacity(0.18), Colors.white.withOpacity(0.10)],
                ),
                border: Border.all(color: Colors.white.withOpacity(0.35)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<T>(
                  isExpanded: true,
                  isDense: false,
                  menuMaxHeight: 320,
                  dropdownColor: const Color(0xFF263238), // dark dropdown
                  iconEnabledColor: Colors.white,
                  hint: Text(
                    labelText,
                    style: const TextStyle(color: Colors.white70, fontFamily: AppConst.fontPrimary),
                  ),
                  value: value,
                  items: items
                      .map(
                        (e) => DropdownMenuItem<T>(
                          value: e,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6.0),
                            child: Text(
                              getLabel(e),
                              style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: isLoading ? null : onChanged,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),

        // Loading / Error helpers
        if (isLoading)
          const Text(
            'Loading schools…',
            style: TextStyle(color: Colors.white70, fontSize: 12, fontFamily: AppConst.fontPrimary),
          ),
        if (!isLoading && errorText != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  'Failed to load schools: $errorText',
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontFamily: AppConst.fontPrimary),
                ),
              ),
              TextButton(
                onPressed: onRetry, // triggers _fetchSchools(force: true)
                child: const Text('Retry'),
              ),
            ],
          ),
      ],
    );
  }
}

// ===== Password field (glassy, with toggle + inline policy hint) =====
class _PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String labelText;
  final bool showPolicyHint;

  const _PasswordField({
    required this.controller,
    required this.labelText,
    this.showPolicyHint = false,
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
          borderRadius: BorderRadius.circular(AppConst.brField),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppConst.brField),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.white.withOpacity(0.18), Colors.white.withOpacity(0.10)],
                ),
                border: Border.all(color: Colors.white.withOpacity(0.35)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                obscureText: _obscure,
                keyboardType: TextInputType.visiblePassword,
                style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
                cursorColor: Colors.white70,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: widget.labelText,
                  hintStyle: const TextStyle(color: Colors.white70, fontFamily: AppConst.fontPrimary),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: InputBorder.none,
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, color: Colors.white, size: 18),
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

// ===== Glass button (unchanged) =====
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
        onTapDown: (_) {
          if (canTap) setState(() => _pressed = true);
        },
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
