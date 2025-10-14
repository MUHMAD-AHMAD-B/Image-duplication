// ignore_for_file: deprecated_member_use, unused_element

import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/constants.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';

import 'package:image_duplication_mobile_ui/state_management/profile_provider.dart';
import 'package:image_duplication_mobile_ui/state_management/user_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  // Bottom nav state
  int _current = 3;

  // Controllers
  final _first = TextEditingController();
  final _last  = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();

  // Dirty flag for Save pill
  bool _dirty = false;

  // Prevent marking dirty while programmatically seeding controllers
  bool _seeding = false;

  // Save pill animation
  late final AnimationController _saveCtl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  late final Animation<double> _scale =
      Tween(begin: 0.8, end: 1.0).animate(_saveCtl);
  late final Animation<double> _fade =
      Tween(begin: 0.0, end: 1.0).animate(_saveCtl);

  void _markDirty() {
    if (_seeding) return; // ignore programmatic text sets
    if (!_dirty) {
      setState(() => _dirty = true);
      _saveCtl.forward();
    }
  }

  @override
  void initState() {
    super.initState();

    // Mark dirty on user edits
    for (final c in [_first, _last, _phone, _email]) {
      c.addListener(_markDirty);
    }

    // Auto-fetch profile + schools on first frame
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prov = context.read<ProfileProvider>();
      final userId = context.read<UserProvider>().userId ?? 0;
      if (userId != 0) {
        await prov.fetchFromServer(userId: userId);
        await prov.fetchSchools();
        if (mounted) _applyProviderToControllers(prov);
      } else {
        // Still load schools so dropdown has data for when user logs in
        await context.read<ProfileProvider>().fetchSchools();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final prov = context.read<ProfileProvider>();
    _applyProviderToControllers(prov);
  }

  void _applyProviderToControllers(ProfileProvider p) {
    _seeding = true;
    try {
      if (_first.text  != p.firstName) _first.text  = p.firstName;
      if (_last.text   != p.lastName)  _last.text   = p.lastName;
      if (_phone.text  != p.phone)     _phone.text  = p.phone;
      if (_email.text  != p.email)     _email.text  = p.email;

      // Seeding should not flip the Save pill on
      if (_dirty) {
        setState(() {
          _dirty = false;
          _saveCtl.reverse();
        });
      }
    } finally {
      _seeding = false;
    }
  }

  @override
  void dispose() {
    for (final c in [_first, _last, _phone, _email]) {
      c.dispose();
    }
    _saveCtl.dispose();
    super.dispose();
  }

  // --------------- Navigation ---------------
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

  Future<bool> _handleBack() async {
    Navigator.of(context).pushNamedAndRemoveUntil(R.home, (route) => false);
    return false; // prevent default pop
  }

  void _logout() {
    Navigator.of(context).pushNamedAndRemoveUntil(R.login, (route) => false);
  }

  // --------------- Actions ---------------
  Future<void> _refreshFromServer() async {
    final prov = context.read<ProfileProvider>();
    final userId = context.read<UserProvider>().userId ?? 0;
    if (userId == 0) return;

    await prov.fetchFromServer(userId: userId);
    if (mounted) {
      final msg = prov.error == null ? 'Profile refreshed' : 'Refresh failed';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      if (prov.error == null) _applyProviderToControllers(prov);
    }
  }

  Future<void> _saveProfile() async {
    FocusScope.of(context).unfocus();
    final prov = context.read<ProfileProvider>();
    final userId = context.read<UserProvider>().userId ?? 0;
    if (userId == 0) return;

    // Push controller values to provider
    prov.updateLocal(
      firstName_: _first.text.trim(),
      lastName_:  _last.text.trim(),
      phone_:     _phone.text.trim(),
      email_:     _email.text.trim(),
    );

    await prov.saveToServer(userId: userId);

    if (mounted) {
      setState(() => _dirty = false);
      _saveCtl.reverse();
      final msg = prov.error == null ? 'Profile saved' : 'Save failed';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  // --------------- UI ---------------
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return WillPopScope(
      onWillPop: _handleBack,
      child: Scaffold(
        backgroundColor: AppColours.outerDark,
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Consumer<ProfileProvider>(
            builder: (context, prov, _) {
              if (!prov.loading && prov.error == null) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _applyProviderToControllers(prov);
  });
}

              return Center(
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

                      // Content
                      Column(
                        children: [
                          // Header
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    'YOUR PROFILE',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 25,
                                      fontWeight: FontWeight.w800,
                                      fontFamily: AppConst.fontPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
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

                          // Loading/error banner
                          if (prov.loading || prov.error != null) ...[
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Row(
                                children: [
                                  if (prov.loading)
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  if (prov.loading) const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      prov.loading
                                          ? 'Fetching profile…'
                                          : 'Failed to fetch profile: ${prov.error}',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                        fontFamily: AppConst.fontPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 22),

                          // Static App Logo (no profile photo upload)
                          Container(
                            width: 210,
                            height: 210,
                            decoration: const BoxDecoration(shape: BoxShape.circle),
                            child: ClipOval(
                              child: Image.asset(
                                "assets/logo.png",
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Fields + School dropdown
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              children: [
                                _GlassField(hint: 'First name', controller: _first),
                                const SizedBox(height: 12),
                                _GlassField(hint: 'Last name', controller: _last),
                                const SizedBox(height: 12),
                                _GlassField(
                                  hint: 'Email',
                                  controller: _email,
                                  keyboardType: TextInputType.emailAddress,
                                ),
                                const SizedBox(height: 12),

                                // --- School Dropdown ---
                                _GlassDropdown<int>(
                                  hint: 'School',
                                  value: prov.schoolId,
                                  isLoading: prov.schoolsLoading,
                                  items: prov.schools
                                      .map((s) => DropdownMenuItem<int>(
                                            value: s.id,
                                            child: Text(s.name,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontFamily: AppConst.fontPrimary,
                                                )),
                                          ))
                                      .toList(),
                                  onChanged: (val) {
                                    prov.setSchoolById(val);
                                    _markDirty();
                                  },
                                ),

                                // If you also want Phone visible:
                                // const SizedBox(height: 12),
                                // _GlassField(hint: 'Phone', controller: _phone, keyboardType: TextInputType.phone),
                              ],
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Logout
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            child: _GlassButton(
                              label: 'Logout',
                              onPressed: _logout,
                            ),
                          ),

                          const Spacer(),

                          // Bottom nav
                          _FrostNavBar(currentIndex: _current, onTap: _onNavTap),
                        ],
                      ),

                      // Save pill
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 70,
                        child: IgnorePointer(
                          ignoring: !_dirty || prov.loading,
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
              );
            },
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
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
              _NavItem(icon: Icons.home_rounded,     index: 0, current: currentIndex, onTap: onTap),
              _NavItem(icon: Icons.history_rounded,  index: 1, current: currentIndex, onTap: onTap),
              _NavItem(icon: Icons.settings_rounded, index: 2, current: currentIndex, onTap: onTap),
              _NavItem(icon: Icons.person_rounded,   index: 3, current: currentIndex, onTap: onTap),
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

  const _GlassButton({
    required this.label,
    required this.onPressed,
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

class _GlassDropdown<T> extends StatelessWidget {
  const _GlassDropdown({
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
    this.isLoading = false,
  });

  final String hint;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppConst.brField.toDouble());
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: radius,
            border: Border.all(color: Colors.white.withOpacity(0.35)),
          ),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<T>(
                    isExpanded: true,
                    value: value,
                    hint: Text(
                      hint,
                      style: const TextStyle(
                        color: Color(0xFFEFF2F2),
                        fontSize: 16,
                        fontFamily: AppConst.fontPrimary,
                      ),
                    ),
                    dropdownColor: const Color(0xFF2D2F31),
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: AppConst.fontPrimary,
                    ),
                    items: items,
                    onChanged: isLoading ? null : onChanged,
                    icon: isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.0),
                          )
                        : const Icon(Icons.keyboard_arrow_down, color: Colors.white70),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
