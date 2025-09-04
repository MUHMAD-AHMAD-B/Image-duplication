import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/constants.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _current = 2; // Settings tab

  bool _notifications = true;
  bool _backgroundSync = false;
  String _language = 'English';

  void _onNavTap(int i) {
    if (i == _current) return;
    setState(() => _current = i);

    if (i == 0) {
      Navigator.of(context).pushNamedAndRemoveUntil(R.home, (r) => false);
    } else if (i == 1) {
      Navigator.pushReplacementNamed(context, R.history);
    } else if (i == 2) {
      // already here
    } else if (i == 3) {
      Navigator.pushReplacementNamed(context, R.profile);
    }
  }

  Future<bool> _handleBack() async {
    Navigator.of(context).pushNamedAndRemoveUntil(R.home, (route) => false);
    return false; // block default pop
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final topInset = mq.padding.top;            // status/notification bar height
    final bottomInset = mq.padding.bottom;      // gesture/home indicator area
    final kbInset = mq.viewInsets.bottom;       // keyboard height if visible

    return WillPopScope(
      onWillPop: _handleBack,
      child: Scaffold(
        backgroundColor: AppColours.outerDark,
        body: SafeArea(                         // <-- prevents overlap with status bar
          top: true,
          bottom: false,                        // we'll handle bottom manually for navbar
          child: Center(
            child: SizedBox.expand(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColours.innerDark,
                  borderRadius: BorderRadius.circular(AppConst.brCard),
                ),
                child: Stack(
                  children: [
                    // diagonal accent band
                    ClipPath(
                      clipper: _TopLeftGapDiagonalClipper(),
                      child: Container(color: AppColours.accent),
                    ),

                    Column(
                      children: [
                        // ===== Header =====
                        Padding(
                          padding: EdgeInsets.fromLTRB(20, 12, 5, 0), // small, consistent top padding
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Expanded(
                                child: Text(
                                  'SETTINGS',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 25,
                                    fontWeight: FontWeight.w800,
                                    fontFamily: AppConst.fontPrimary,
                                  ),
                                ),
                              ),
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

                        // ===== Body =====
                        Expanded(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              8,
                              16,
                              8 + kbInset, // keep content above keyboard
                            ),
                            child: Column(
                              children: [
                                // --- App Section ---
                                const _SectionTitle('App'),
                                const SizedBox(height: 8),
                                _GlassSwitchTile(
                                  icon: Icons.notifications_active_outlined,
                                  title: 'Notifications',
                                  subtitle: 'Allow alerts and updates',
                                  value: _notifications,
                                  onChanged: (v) => setState(() => _notifications = v),
                                ),
                                const SizedBox(height: 10),
                                _GlassSwitchTile(
                                  icon: Icons.sync_outlined,
                                  title: 'Background sync',
                                  subtitle: 'Keep data fresh in the background',
                                  value: _backgroundSync,
                                  onChanged: (v) => setState(() => _backgroundSync = v),
                                ),
                                const SizedBox(height: 10),
                                _GlassDropdownTile<String>(
                                  icon: Icons.language_outlined,
                                  title: 'Language',
                                  value: _language,
                                  items: const ['English', 'Urdu']
                                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                                      .toList(),
                                  onChanged: (v) => setState(() => _language = v ?? _language),
                                ),
                                const SizedBox(height: 18),

                                // --- Account Section ---
                                const _SectionTitle('Account'),
                                const SizedBox(height: 8),
                                _GlassActionTile(
                                  icon: Icons.lock_reset_rounded,
                                  title: 'Change password',
                                  onTap: () => Navigator.of(context).pushNamed(R.changepass),
                                ),
                                const SizedBox(height: 10),
                                _GlassActionTile(
                                  icon: Icons.download_rounded,
                                  title: 'Export my data',
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Export started (mock)')),
                                    );
                                  },
                                ),

                                // --- About Section ---
                                const _SectionTitle('About'),
                                const SizedBox(height: 8),
                                _GlassStaticTile(
                                  icon: Icons.info_outline_rounded,
                                  title: 'Version',
                                  trailing: const Text(
                                    '1.0.0',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontFamily: AppConst.fontPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // Footer text
                                const Text(
                                  'Created by Ahmad Bhatti, Saad, Ishtiaq and Moeez',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    fontFamily: AppConst.fontPrimary,
                                  ),
                                ),
                                // Add a spacer so the scrollable content doesn't hide behind the navbar
                                SizedBox(height: 12 + bottomInset),
                              ],
                            ),
                          ),
                        ),

                        // ===== Bottom nav (shared) =====
                        Padding(
                          padding: EdgeInsets.only(bottom: bottomInset), // <-- keep above gesture area
                          child: _FrostNavBar(currentIndex: _current, onTap: _onNavTap),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ==================== Widgets ====================

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);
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

class _GlassSwitchTile extends StatelessWidget {
  const _GlassSwitchTile({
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
    return _GlassTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(title, style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: AppConst.fontPrimary)),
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

class _GlassDropdownTile<T> extends StatelessWidget {
  const _GlassDropdownTile({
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
    return _GlassTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(title, style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary)),
      trailing: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          dropdownColor: const Color(0xFF2A2F2B),
          style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
          iconEnabledColor: Colors.white,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _GlassActionTile extends StatelessWidget {
  const _GlassActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _GlassTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(title, style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white70),
      onTap: onTap,
    );
  }
}

class _GlassStaticTile extends StatelessWidget {
  const _GlassStaticTile({
    required this.icon,
    required this.title,
    required this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return _GlassTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(title, style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary)),
      trailing: trailing,
    );
  }
}

class _GlassTile extends StatelessWidget {
  const _GlassTile({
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
                        style: const TextStyle(fontSize: 15, color: Colors.white, fontFamily: AppConst.fontPrimary),
                        child: title,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        DefaultTextStyle.merge(
                          style: const TextStyle(fontSize: 12, color: Colors.white70, fontFamily: AppConst.fontPrimary),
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

// ===== Frosted NavBar (shared look) =====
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
