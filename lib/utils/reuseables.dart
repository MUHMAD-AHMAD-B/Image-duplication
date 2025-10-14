// lib/widgets/reusables.dart
// ============================================================================
// Reusable UI Components (Single File, Separated by Sections)
// Depends on: AppColours, AppConst
// ============================================================================

// ignore_for_file: deprecated_member_use

import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/constants.dart';

// ============================================================================
// SECTION A — Section Title
// ============================================================================

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 14,
          letterSpacing: 0.2,
          fontFamily: AppConst.fontPrimary,
        ),
      ),
    );
  }
}

// ============================================================================
// SECTION B — Glass List Tiles (Base + Variants)
// ============================================================================

class GlassTile extends StatelessWidget {
  const GlassTile({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final Widget leading;
  final Widget title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              border: Border.all(color: Colors.white24),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DefaultTextStyle.merge(
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.white,
                          fontFamily: AppConst.fontPrimary,
                        ),
                        child: title,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        DefaultTextStyle.merge(
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                            fontFamily: AppConst.fontPrimary,
                          ),
                          child: subtitle!,
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 12),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GlassSwitchTile extends StatelessWidget {
  const GlassSwitchTile({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GlassTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontFamily: AppConst.fontPrimary,
              ),
            ),
      trailing: Switch.adaptive(
        value: value,
        activeColor: Colors.white,
        activeTrackColor: AppColours.accent.withOpacity(0.7),
        onChanged: onChanged,
      ),
      onTap: () => onChanged(!value),
    );
  }
}

class GlassDropdownTile<T> extends StatelessWidget {
  const GlassDropdownTile({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return GlassTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
      ),
      trailing: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          dropdownColor: AppColours.innerDark,
          style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
          iconEnabledColor: Colors.white,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class GlassActionTile extends StatelessWidget {
  const GlassActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white70),
      onTap: onTap,
    );
  }
}

class GlassStaticTile extends StatelessWidget {
  const GlassStaticTile({
    super.key,
    required this.icon,
    required this.title,
    required this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return GlassTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
      ),
      trailing: trailing,
    );
  }
}

// ============================================================================
// SECTION C — Frosted Bottom Navigation Bar
// ============================================================================

class FrostNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const FrostNavBar({super.key, required this.currentIndex, required this.onTap});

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
            children: const [
              _NavItem(icon: Icons.home_rounded, index: 0),
              _NavItem(icon: Icons.history_rounded, index: 1),
              _NavItem(icon: Icons.settings_rounded, index: 2),
              _NavItem(icon: Icons.person_rounded, index: 3),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.index});
  final IconData icon;
  final int index;

  @override
  Widget build(BuildContext context) {
    final inherited = _FrostNavBarScope.of(context)!;
    final active = inherited.currentIndex == index;
    return GestureDetector(
      onTap: () => inherited.onTap(index),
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

// Inherited scope to pass callbacks/currentIndex down without rebuilding parent.
class _FrostNavBarScope extends InheritedWidget {
  const _FrostNavBarScope({
    required super.child,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static _FrostNavBarScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FrostNavBarScope>();

  @override
  bool updateShouldNotify(_FrostNavBarScope oldWidget) =>
      oldWidget.currentIndex != currentIndex || oldWidget.onTap != onTap;
}

extension FrostNavBarX on FrostNavBar {
  Widget withScope({required int currentIndex, required ValueChanged<int> onTap}) {
    return _FrostNavBarScope(
      currentIndex: currentIndex,
      onTap: onTap,
      child: this,
    );
  }
}

// ============================================================================
// SECTION D — Decorative Clipper(s)
// ============================================================================

class TopLeftGapDiagonalClipper extends CustomClipper<Path> {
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
