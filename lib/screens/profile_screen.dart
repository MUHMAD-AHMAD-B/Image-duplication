import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/constants.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  int _current = 3;

  final _name = TextEditingController();
  final _user = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _dept = TextEditingController();
  final _desig = TextEditingController();

  bool _dirty = false;

  late final AnimationController _saveCtl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  late final Animation<double> _scale =
      Tween(begin: 0.8, end: 1.0).animate(_saveCtl);
  late final Animation<double> _fade =
      Tween(begin: 0.0, end: 1.0).animate(_saveCtl);

  void _markDirty() {
    if (!_dirty) {
      setState(() => _dirty = true);
      _saveCtl.forward();
    }
  }

  @override
  void initState() {
    super.initState();
    _name.text = '';
    _user.text = '';
    _phone.text = '';
    _email.text = '';
    _dept.text = '';
    _desig.text = '';
    for (final c in [_name, _user, _phone, _email, _dept, _desig]) {
      c.addListener(_markDirty);
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _user, _phone, _email, _dept, _desig]) {
      c.dispose();
    }
    _saveCtl.dispose();
    super.dispose();
  }

  void _onNavTap(int i) {
    if (i == _current) return;
    setState(() => _current = i);

    if (i == 0) {
      Navigator.of(context).pushNamedAndRemoveUntil(R.home, (route) => false);
    } else if (i == 1) {
      Navigator.pushReplacementNamed(context, R.history);
    } else if (i == 2) {
      Navigator.pushReplacementNamed(context, R.settings);
    } else if (i == 3) {
      // already here
    }
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    setState(() => _dirty = false);
    _saveCtl.reverse();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile saved')));
  }

  void _logout() {
    Navigator.of(context).pushNamedAndRemoveUntil(R.login, (route) => false);
  }

  Future<bool> _handleBack() async {
    Navigator.of(context).pushNamedAndRemoveUntil(R.home, (route) => false);
    return false; // prevent default pop
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return WillPopScope(
      onWillPop: _handleBack,
      child: Scaffold(
        backgroundColor: AppColours.outerDark,
        resizeToAvoidBottomInset:
            false, // keep layout fixed; prevents overflow when keyboard shows
        body: SafeArea(
          child: Center(
            child: Container(
              width: size.width,
              height: size.height,
              decoration: BoxDecoration(
                color: AppColours.innerDark,
                borderRadius: BorderRadius.circular(AppConst.brCard),
              ),
              child: Stack(
                children: [
                  // Accent band
                  ClipPath(
                    clipper: _TopLeftGapDiagonalClipper(),
                    child: Container(color: AppColours.accent),
                  ),

                  // Content (fixed height, no scroll)
                  Column(
                    children: [
                      // Header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 0, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'YOUR PROFILE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                fontFamily: AppConst.fontPrimary,
                              ),
                            ),
                            SizedBox(width: 160,),
                            Image.asset(
                              'assets/punjab_emblem.png',
                              width: 52,
                              height: 42,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.eco_outlined,
                                color: Colors.white70,
                                size: 26,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Avatar
                      GestureDetector(
                        onTap: () {
                          _markDirty();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Avatar changed (mock)')),
                          );
                        },
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFB388FF), Color(0xFF7C4DFF)],
                            ),
                          ),
                          child: const Icon(Icons.person,
                              color: Colors.white, size: 52),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Fields
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            _GlassField(hint: 'Full name', controller: _name),
                            const SizedBox(height: 12),
                            _GlassField(hint: 'Username', controller: _user),
                            const SizedBox(height: 12),
                            _GlassField(
                              hint: 'Phone number',
                              controller: _phone,
                              keyboardType: TextInputType.phone,
                            ),
                            const SizedBox(height: 12),
                            _GlassField(
                              hint: 'Email',
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 12),
                            _GlassField(hint: 'School', controller: _dept),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Logout
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        child: _GlassButton(
                          label: 'Logout',
                          filled: true,
                          onPressed: _logout,
                        ),
                      ),

                      const Spacer(),

                      // Bottom nav remains visible even with keyboard
                      _FrostNavBar(currentIndex: _current, onTap: _onNavTap),
                    ],
                  ),

                  // Save pill: FIXED position above bottom nav (does NOT follow keyboard)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 70, // just above nav bar
                    child: IgnorePointer(
                      ignoring: !_dirty,
                      child: _SavePill(
                        scale: _scale,
                        fade: _fade,
                        onPressed: _saveProfile,
                      ),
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

// ===== Save pill =====
class _SavePill extends StatelessWidget {
  const _SavePill({
    required this.scale,
    required this.fade,
    required this.onPressed,
  });

  final Animation<double> scale;
  final Animation<double> fade;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: scale,
      child: FadeTransition(
        opacity: fade,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColours.accent,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                )
              ],
            ),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
              ),
              onPressed: onPressed,
              icon: const Icon(Icons.save_rounded),
              label: const Text(
                'Save',
                style: TextStyle(fontSize: 16, fontFamily: AppConst.fontPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ===== Frosted NavBar =====
class _FrostNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _FrostNavBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            border: const Border(top: BorderSide(color: Colors.white24)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                index: 0,
                current: currentIndex,
                onTap: onTap,
              ),
              _NavItem(
                icon: Icons.history_rounded,
                index: 1,
                current: currentIndex,
                onTap: onTap,
              ),
              _NavItem(
                icon: Icons.settings_rounded,
                index: 2,
                current: currentIndex,
                onTap: onTap,
              ),
              _NavItem(
                icon: Icons.person_rounded,
                index: 3,
                current: currentIndex,
                onTap: onTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final int index;
  final int current;
  final ValueChanged<int> onTap;
  const _NavItem({
    required this.icon,
    required this.index,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = current == index;
    return GestureDetector(
      onTap: () => onTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: active ? Colors.white.withOpacity(0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          icon,
          size: 26,
          color: active ? Colors.white : Colors.white70,
        ),
      ),
    );
  }
}

// ===== Accent band shape =====
class _TopLeftGapDiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(size.width * 0.89, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width * 0.89, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// ===== Reusable widgets =====
class _GlassButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool filled;

  const _GlassButton({
    required this.label,
    required this.onPressed,
    this.filled = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: AppConst.btnHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppConst.brField),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.fromARGB(255, 2, 89, 31),
              Color.fromARGB(255, 3, 131, 3),
            ],
          ),
          border: Border.all(
            color: Colors.white54,
            width: 1.2,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              fontFamily: AppConst.fontPrimary,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassField extends StatelessWidget {
  const _GlassField({
    required this.hint,
    required this.controller,
    this.keyboardType,
  });

  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppConst.brField.toDouble());
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: 48,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: radius,
            border: Border.all(color: Colors.white.withOpacity(0.35)),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: const TextStyle(
              color: Colors.white,
              fontFamily: AppConst.fontPrimary,
            ),
            cursorColor: Colors.white70,
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: '',
              hintStyle: TextStyle(
                color: Color(0xFFEFF2F2),
                fontSize: 16,
                fontFamily: AppConst.fontPrimary,
              ),
            ).copyWith(hintText: hint),
          ),
        ),
      ),
    );
  }
}
