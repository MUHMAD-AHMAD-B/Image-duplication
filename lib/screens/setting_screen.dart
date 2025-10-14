// ignore_for_file: deprecated_member_use, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/constants.dart';
import 'package:image_duplication_mobile_ui/utils/reuseables.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // ---- Bottom nav state ----
  int _current = 2; // Settings tab

  // ---- Settings model (defaults) ----
  bool _notifications = true;
  bool _backgroundSync = false;
  String _language = 'English';

  // ---- Preference keys ----
  static const _kNotifications = 'settings_notifications';
  static const _kBackgroundSync = 'settings_background_sync';
  static const _kLanguage = 'settings_language';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notifications   = prefs.getBool(_kNotifications) ?? true;
      _backgroundSync  = prefs.getBool(_kBackgroundSync) ?? false;
      _language        = prefs.getString(_kLanguage) ?? 'English';
    });
  }

  Future<void> _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _saveString(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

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
    final bottomInset = mq.padding.bottom;      // gesture/home indicator area
    final kbInset = mq.viewInsets.bottom;       // keyboard height if visible

    return WillPopScope(
      onWillPop: _handleBack,
      child: Scaffold(
        backgroundColor: AppColours.outerDark,
        body: SafeArea(
          top: true,
          bottom: false, // we handle bottom manually for navbar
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
                      clipper: TopLeftGapDiagonalClipper(),
                      child: Container(color: AppColours.accent),
                    ),

                    Column(
                      children: [
                        // ===== Header (dynamic spacing) =====
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Text(
                                'SETTINGS',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: AppConst.fontPrimary,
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
                                const SectionTitle('App'),
                                const SizedBox(height: 8),
                                GlassSwitchTile(
                                  icon: Icons.notifications_active_outlined,
                                  title: 'Notifications',
                                  subtitle: 'Allow alerts and updates',
                                  value: _notifications,
                                  onChanged: (v) async {
                                    setState(() => _notifications = v);
                                    await _saveBool(_kNotifications, v);
                                  },
                                ),
                                const SizedBox(height: 10),
                                GlassSwitchTile(
                                  icon: Icons.sync_outlined,
                                  title: 'Background sync',
                                  subtitle: 'Keep data fresh in the background',
                                  value: _backgroundSync,
                                  onChanged: (v) async {
                                    setState(() => _backgroundSync = v);
                                    await _saveBool(_kBackgroundSync, v);
                                  },
                                ),
                                const SizedBox(height: 10),
                                GlassDropdownTile<String>(
                                  icon: Icons.language_outlined,
                                  title: 'Language',
                                  value: _language,
                                  items: const ['English', 'Urdu']
                                      .map((e) => DropdownMenuItem(
                                            value: e,
                                            child: Text(e),
                                          ))
                                      .toList(),
                                  onChanged: (v) async {
                                    if (v == null) return;
                                    setState(() => _language = v);
                                    await _saveString(_kLanguage, v);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Language set to $v')),
                                    );
                                  },
                                ),
                                const SizedBox(height: 18),

                                // --- Account Section ---
                                const SectionTitle('Account'),
                                const SizedBox(height: 8),
                                GlassActionTile(
                                  icon: Icons.lock_reset_rounded,
                                  title: 'Change password',
                                  onTap: () => Navigator.of(context).pushNamed(R.changepass),
                                ),
                                const SizedBox(height: 10),
                                GlassActionTile(
                                  icon: Icons.download_rounded,
                                  title: 'Export my data',
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Export started (mock)')),
                                    );
                                  },
                                ),
                                const SizedBox(height: 10),
                                GlassActionTile(
                                  icon: Icons.question_mark,
                                  title: 'FAQ',
                                  onTap: () => Navigator.of(context).pushNamed(R.faq),
                                ),

                                // --- About Section ---
                                const SectionTitle('About'),
                                const SizedBox(height: 8),
                                GlassStaticTile(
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
                                // prevent scrollable content from being hidden by navbar
                                SizedBox(height: 12 + bottomInset),
                              ],
                            ),
                          ),
                        ),

                        // ===== Bottom nav (shared) =====
                        Padding(
                          padding: EdgeInsets.only(bottom: bottomInset),
                          child: FrostNavBar(currentIndex: _current, onTap: _onNavTap)
                              .withScope(currentIndex: _current, onTap: _onNavTap),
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
