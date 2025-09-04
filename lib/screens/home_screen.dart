import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/screens/gallery_screen.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/constants.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _current = 0;

  void _onNavTap(int i) {
    if (_current == i) return; // already here
    setState(() => _current = i);

    if (i == 0) {
      // already on Home
      return;
    } else if (i == 1) {
      Navigator.pushReplacementNamed(context, R.history);
    } else if (i == 2) {
      Navigator.pushReplacementNamed(context, R.settings);
    } else if (i == 3) {
      Navigator.pushReplacementNamed(context, R.profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColours.outerDark,
      body: SafeArea( // ✅ prevents covering the status/notification bar
        child: Center(
          child: Container(
            width: double.infinity,   // ✅ respect SafeArea / available width
            height: double.infinity,  // ✅ respect SafeArea / available height
            decoration: BoxDecoration(
              color: AppColours.innerDark,
              borderRadius: BorderRadius.circular(AppConst.brCard),
            ),
            child: Stack(
              children: [
                // Diagonal accent
                ClipPath(
                  clipper: _TopLeftGapDiagonalClipper(),
                  child: Container(color: AppColours.accent),
                ),

                Column(
                  children: [
                    // ===== Header =====
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 16, 0, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.topRight,
                            child: Image.asset(
                              "assets/punjab_emblem.png",
                              width: 80,
                              height: 60,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.eco_outlined,
                                color: Colors.white70,
                                size: 28,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              "DASHBOARD",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                fontFamily: AppConst.fontPrimary,
                              ),
                            ),
                          ),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              "Image Duplication",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                fontFamily: AppConst.fontPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ===== Big centered tiles =====
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(30, 0, 30, 0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _DashTile(
                              icon: "assets/camera_icon.png",
                              label: "Camera",
                              dark: true,
                              onTap: () {
                                Navigator.of(context).pushNamed(R.camera);
                              },
                            ),
                            const SizedBox(height: 20),
                            _DashTile(
                              icon: "assets/gallery_icon.png",
                              label: "Gallery",
                              dark: false,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const GalleryScreen(),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 20),
                            _DashTile(
                              icon: "assets/alert_icon.png",
                              label: "Alerts",
                              dark: true,
                              onTap: () {
                                Navigator.of(context).pushNamed(R.duplicateAlert);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ===== Bottom nav (frosted) =====
                    _FrostNavBar(currentIndex: _current, onTap: _onNavTap),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// === Dashboard tile ===
class _DashTile extends StatelessWidget {
  final String icon;
  final String label;
  final bool dark;
  final VoidCallback onTap;

  const _DashTile({
    required this.icon,
    required this.label,
    this.dark = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      height: 110,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
        color: dark
            ? const Color.fromARGB(94, 70, 73, 70)
            : Colors.white.withOpacity(0.14),
      ),
      child: Row(
        children: [
          Image.asset(
            icon,
            width: 100,
            height: 100,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.image, color: Colors.white70, size: 32),
          ),
          const SizedBox(width: 20),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w700,
              fontFamily: AppConst.fontPrimary,
            ),
          ),
        ],
      ),
    );

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: tile,
        ),
      ),
    );
  }
}

// === Frosted NavBar (shared look) ===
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
        child: Icon(icon, size: 26, color: active ? Colors.white : Colors.white70),
      ),
    );
  }
}

// === Diagonal band ===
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
