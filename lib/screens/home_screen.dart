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
    final mq = MediaQuery.of(context);
    final bottomInset = mq.padding.bottom;

    // Unified horizontal padding so headers align with tiles
    const double hPad = 30.0;
    const double gap = 16.0;

    // Compute a responsive square size for the two grid tiles (Camera, Gallery)
    final double squareSize =
        ((mq.size.width - (hPad * 2) - gap) / 2).clamp(96.0, 220.0);

    return Scaffold(
      // keeps content painting behind overlays if you move the bar later
      extendBody: true,
      backgroundColor: AppColours.outerDark,
      body: SafeArea(
        top: true,
        bottom: false,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: AppColours.innerDark,
            borderRadius: BorderRadius.circular(AppConst.brCard),
          ),
          child: Stack(
            children: [
              // Diagonal accent background
              ClipPath(
                clipper: _TopLeftGapDiagonalClipper(),
                child: Container(color: AppColours.accent),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ===== Header (aligned with tiles via symmetric horizontal padding) =====
                  Padding(
                    padding: const EdgeInsets.fromLTRB(hPad, 12, 0, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.topRight,
                          child: Image.asset(
                            "assets/punjab_emblem.png",
                            width: 62,
                            height: 54,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.eco_outlined,
                              color: Colors.white70,
                              size: 28,
                            ),
                          ),
                        ),
                        const SizedBox(height: 62),
                        const Text(
                          "DASHBOARD",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            fontFamily: AppConst.fontPrimary,
                          ),
                        ),
                        const Text(
                          "Image Duplication",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            fontFamily: AppConst.fontPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ===== Main tiles (no scroll view) =====
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: hPad),
                    child: Column(
                      children: [
                        // Row of two SQUARE tiles (Camera, Gallery)
                        Row(
                          children: [
                            _SquareDashTile(
                              size: squareSize,
                              icon: "assets/camera_icon.png",
                              label: "Camera",
                              dark: true,
                              onTap: () => Navigator.of(context).pushNamed(R.camera),
                            ),
                            const SizedBox(width: gap),
                            _SquareDashTile(
                              size: squareSize,
                              icon: "assets/gallery_icon.png",
                              label: "Gallery",
                              dark: false,
                              onTap: () => Navigator.of(context).pushNamed(R.gallery),
                            ),
                          ],
                        ),

                        const SizedBox(height: gap),

                        // Wide tile: Comparison
                        _DashTile(
                          icon: "assets/comparison_icon.png",
                          label: "Comparison",
                          dark: false,
                          onTap: () => Navigator.of(context).pushNamed(R.compare),
                          height: 110,
                        ),

                        const SizedBox(height: gap),

                        // Wide tile: Alerts
                        _DashTile(
                          icon: "assets/alert_icon.png",
                          label: "Alerts",
                          dark: true,
                          onTap: () => Navigator.of(context).pushNamed(R.duplicateAlert),
                          height: 110,
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // ===== Bottom nav (frosted) =====
                  Padding(
                    padding: EdgeInsets.only(bottom: bottomInset),
                    child: _FrostNavBar(currentIndex: _current, onTap: _onNavTap),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// === Square Dashboard tile (for Camera & Gallery) ===
class _SquareDashTile extends StatelessWidget {
  final double size;
  final String icon;
  final String label;
  final bool dark;
  final VoidCallback onTap;

  const _SquareDashTile({
    required this.size,
    required this.icon,
    required this.label,
    this.dark = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
        color: dark
            ? const Color.fromARGB(94, 70, 73, 70)
            : Colors.white.withOpacity(0.14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Increased icon size
          Image.asset(
            icon,
            width: size * 0.65,   // was 0.45
            height: size * 0.65,  // was 0.45
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.image, color: Colors.white70, size: 48),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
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
        child: ClipRect( // <— ensure blur is strictly clipped
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: tile,
          ),
        ),
      ),
    );
  }
}

// === Wide Dashboard tile (Comparison & Alerts) ===
class _DashTile extends StatelessWidget {
  final String icon;
  final String label;
  final bool dark;
  final double height;
  final VoidCallback onTap;

  const _DashTile({
    required this.icon,
    required this.label,
    this.dark = true,
    required this.onTap,
    this.height = 110,
  });

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      height: height,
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
          // Increased icon size
          Image.asset(
            icon,
            width: height * 0.9,   // was height - 10
            height: height * 0.9,  // was height - 10
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.image, color: Colors.white70, size: 48),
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
        child: ClipRect( // <— ensure blur is strictly clipped
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: tile,
          ),
        ),
      ),
    );
  }
}

// === Frosted NavBar (stable BackdropFilter) ===
class _FrostNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _FrostNavBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
      child: ClipRect( // <— ensure the blur is strictly clipped
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            height: 58,
            decoration: BoxDecoration(
              // keep a tiny alpha so there's always something to composite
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
