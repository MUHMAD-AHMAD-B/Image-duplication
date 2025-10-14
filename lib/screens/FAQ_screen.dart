// ignore_for_file: deprecated_member_use, file_names, unused_element_parameter, prefer_final_fields

import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/constants.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';
import 'package:image_duplication_mobile_ui/utils/strings.dart'; // 👈 use strings

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  int _current = 2; // keep Settings highlighted

  void _onNavTap(int i) {
    if (i == _current && i == 2) return;
    if (i == 0) {
      Navigator.of(context).pushNamedAndRemoveUntil(R.home, (r) => false);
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
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColours.outerDark,
      body: SafeArea(
        child: Center(
          child: Container(
            width: size.width, // Set the width to full screen width
            height: size.height, // Set the height to full screen height
            decoration: BoxDecoration(
              color: AppColours.innerDark,
              borderRadius: BorderRadius.circular(AppConst.brCard),
            ),
            child: Stack(
              children: [
                ClipPath(
                  clipper: _TopLeftGapDiagonalClipper(),
                  child: Container(color: AppColours.accent),
                ),

                Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 16, 20, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              AppStrings.faqTitle,                    // "FAQ"
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,                         // was 20
                                fontWeight: FontWeight.w600,          // was w800
                                fontFamily: AppConst.fontPrimary,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          Image.asset(
                            'assets/punjab_emblem.png',
                            width: 40, height: 40, fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                const Icon(Icons.eco_outlined, color: Colors.white70, size: 24),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // FAQ list
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Column(
                          children: const [
                            _FaqTile(question: AppStrings.faqQ1, answer: AppStrings.faqA1),
                            SizedBox(height: 8),
                            _FaqTile(question: AppStrings.faqQ2, answer: AppStrings.faqA2),
                            SizedBox(height: 8),
                            _FaqTile(question: AppStrings.faqQ3, answer: AppStrings.faqA3),
                            SizedBox(height: 8),
                            _FaqTile(question: AppStrings.faqQ4, answer: AppStrings.faqA4),
                            SizedBox(height: 8),
                            _FaqTile(question: AppStrings.faqQ5, answer: AppStrings.faqA5),
                            SizedBox(height: 8),
                            _FaqTile(question: AppStrings.faqQ6, answer: AppStrings.faqA6),
                            SizedBox(height: 14),
                            _FooterCredit(),
                          ],
                        ),
                      ),
                    ),

                    _FrostNavBar(currentIndex: _current, onTap: _onNavTap),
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

// ================ Glass FAQ tile ================
class _FaqTile extends StatefulWidget {
  const _FaqTile({required this.question, required this.answer, super.key});
  final String question;
  final String answer;

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),     // a hair lighter
            border: Border.all(color: Colors.white24),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(
              dividerColor: Colors.transparent,
              splashColor: Colors.white10,
              highlightColor: Colors.white10,
              expansionTileTheme: const ExpansionTileThemeData(
                iconColor: Colors.white,
                collapsedIconColor: Colors.white70,
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
              ),
            ),
            child: ExpansionTile(
              initiallyExpanded: _open,
              onExpansionChanged: (v) => setState(() => _open = v),
              title: Text(
                widget.question,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,                         // was 15
                  fontWeight: FontWeight.w500,             // was w600
                  fontFamily: AppConst.fontPrimary,
                  height: 1.25,
                ),
              ),
              children: [
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.answer,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,                        // keep readable
                      height: 1.42,                        // a tad more airy
                      fontWeight: FontWeight.w400,
                      fontFamily: AppConst.fontPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ================ Footer credit ================
class _FooterCredit extends StatelessWidget {
  const _FooterCredit();

  @override
  Widget build(BuildContext context) {
    return Text(
      AppStrings.createdBy, // "Created by Ahmad Bhatti, Saad, Ishtiaq and Moeez"
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Colors.white70,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        fontFamily: AppConst.fontPrimary,
      ),
    );
  }
}

// ===== Frosted NavBar (shared) =====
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
  const _NavItem({required this.icon, required this.index, required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final active = current == index;
    return GestureDetector(
      onTap: () => onTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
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

// ===== Diagonal band =====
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
