import 'dart:ui' show ImageFilter;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';
import 'package:intl/intl.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int _current = 1; // History tab
  String _sortCriteria = 'Name'; // Sort by default
  final _items = <_HistoryItem>[
    _HistoryItem(
      id: '1',
      fileName: 'Class1.jpg',
      bytes: null,
      mime: 'image/jpeg',
      sizeBytes: 248734,
      uploadedAt: DateTime.now().subtract(const Duration(hours: 2, minutes: 11)),
      school: 'School 1',
    ),
    _HistoryItem(
      id: '2',
      fileName: 'class2.png',
      bytes: null,
      mime: 'image/png',
      sizeBytes: 584001,
      uploadedAt: DateTime.now().subtract(const Duration(days: 1, hours: 3)),
      school: 'School 2',
    ),
    _HistoryItem(
      id: '3',
      fileName: 'class 3.jpg',
      bytes: null,
      mime: 'image/jpeg',
      sizeBytes: 742992,
      uploadedAt: DateTime.now().subtract(const Duration(days: 3, minutes: 17)),
      school: 'School 3',
    ),
  ];

  void _onNavTap(int i) {
    if (i == _current) return;
    setState(() => _current = i);
    if (i == 0) {
      Navigator.of(context).pushNamedAndRemoveUntil(R.home, (r) => false);
    } else if (i == 1) {
      // already here
    } else if (i == 2) {
      Navigator.pushReplacementNamed(context, R.settings);
    } else if (i == 3) {
      Navigator.pushReplacementNamed(context, R.profile);
    }
  }

  Future<bool> _handleBack() async {
    Navigator.of(context).pushNamedAndRemoveUntil(R.home, (route) => false);
    return false; // prevent default pop
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size; // Get full screen size
    final df = DateFormat('dd MMM yyyy • hh:mm a');

    // Sort items based on selected criteria
    _items.sort((a, b) {
      if (_sortCriteria == 'Name') {
        return a.fileName.compareTo(b.fileName);
      } else if (_sortCriteria == 'Date') {
        return a.uploadedAt.compareTo(b.uploadedAt);
      } else {
        return b.uploadedAt.compareTo(a.uploadedAt);
      }
    });

    return WillPopScope(
      onWillPop: _handleBack,
      child: Scaffold(
        backgroundColor: AppColours.outerDark,
        body: SafeArea(
          child: Center(
            child: Container(
              width: size.width, // Full screen width
              height: size.height, // Full screen height
              decoration: BoxDecoration(
                color: AppColours.innerDark,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Stack(
                children: [
                  // Diagonal accent
                  ClipPath(
                    clipper: _TopLeftGapDiagonalClipperHistory(),
                    child: Container(color: AppColours.accent),
                  ),
                  Column(
                    children: [
                      // ===== Header =====
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const SizedBox(width: 6),
                            const Expanded(
                              child: Text(
                                'HISTORY',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Rakkas', // Heading font
                                ),
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (String selected) {
                                setState(() {
                                  _sortCriteria = selected;
                                });
                              },
                              icon: Icon(Icons.sort, color: AppColours.white),
                              color: AppColours.innerDark,
                              itemBuilder: (BuildContext context) {
                                return ['Name', 'Date', 'Newest'].map((String value) {
                                  return PopupMenuItem<String>(
                                    value: value,
                                    child: Text('Sort by $value', style: const TextStyle(color: Colors.white)),
                                  );
                                }).toList();
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // ===== List =====
                      Expanded(
                        child: RefreshIndicator(
                          color: Colors.white,
                          backgroundColor: AppColours.innerDark,
                          onRefresh: () async {
                            // Hook your API refresh/pagination here
                            await Future.delayed(const Duration(milliseconds: 700));
                            setState(() {});
                          },
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final it = _items[index];
                              return _HistoryGlassTile(
                                item: it,
                                dateText: df.format(it.uploadedAt),
                                onPreviewTap: () => _openFullScreen(it),
                                onTap: () => setState(() => it.expanded = !it.expanded),
                                onMenu: (sel) {
                                  if (sel == 'open') _openFullScreen(it);
                                  if (sel == 'delete') {
                                    setState(() => _items.removeAt(index));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Deleted')),
                                    );
                                  }
                                  if (sel == 'share') {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Share coming soon')),
                                    );
                                  }
                                },
                              );
                            },
                          ),
                        ),
                      ),

                      // ===== Bottom nav (shared look) =====
                      _FrostNavBarHistory(currentIndex: _current, onTap: _onNavTap),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openFullScreen(_HistoryItem it) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              BackdropFilter(filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12), child: const SizedBox.expand()),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: it.bytes != null
                      ? Image.memory(it.bytes!, fit: BoxFit.contain)
                      : const Center(child: Icon(Icons.image, color: Colors.white70, size: 64)),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

// ====== DATA MODEL ======
class _HistoryItem {
  _HistoryItem({
    required this.id,
    required this.fileName,
    required this.mime,
    required this.sizeBytes,
    required this.uploadedAt,
    required this.school,
    this.bytes,
    this.meta,
  });

  final String id;
  final String fileName;
  final String mime;
  final int sizeBytes;
  final DateTime uploadedAt;
  final String school;
  final Map<String, dynamic>? meta;
  final Uint8List? bytes;

  bool expanded = false;
}

// ====== TILE WIDGET ======
class _HistoryGlassTile extends StatelessWidget {
  const _HistoryGlassTile({
    required this.item,
    required this.dateText,
    required this.onTap,
    required this.onPreviewTap,
    required this.onMenu,
  });

  final _HistoryItem item;
  final String dateText;
  final VoidCallback onTap;
  final VoidCallback onPreviewTap;
  final void Function(String sel) onMenu;

  @override
  Widget build(BuildContext context) {
    final kb = (item.sizeBytes / 1024).toStringAsFixed(0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              border: Border.all(color: Colors.white24),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    // thumbnail (small)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 46,
                        height: 46,
                        color: Colors.white.withOpacity(0.06),
                        child: item.bytes != null
                            ? Image.memory(item.bytes!, fit: BoxFit.cover)
                            : const Icon(Icons.image_outlined, color: Colors.white70),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // title + meta
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontFamily: 'Roboto', // Normal text font
                              )),
                          const SizedBox(height: 2),
                          Text(
                            '$dateText • ${item.mime} • ${kb} KB',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontFamily: 'Times', // Normal text font
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // menu
                    PopupMenuButton<String>(
                      color: const Color(0xFF2A2F2B),
                      onSelected: onMenu,
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'open', child: Text('Open', style: TextStyle(color: Colors.white))),
                        PopupMenuItem(value: 'share', child: Text('Share', style: TextStyle(color: Colors.white))),
                        PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.white))),
                      ],
                      icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
                    ),
                  ],
                ),

                // expanded preview + details
                if (item.expanded) ...[
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // bigger preview inside tile
                      GestureDetector(
                        onTap: onPreviewTap,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            width: 110,
                            height: 110,
                            color: Colors.white.withOpacity(0.06),
                            child: item.bytes != null
                                ? Image.memory(item.bytes!, fit: BoxFit.cover)
                                : const Center(
                                    child: Icon(Icons.image, color: Colors.white70, size: 36),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // details
                      Expanded(
                        child: DefaultTextStyle(
                          style: const TextStyle(color: Colors.white, fontFamily: 'Roboto'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _kv('Uploaded', dateText),
                              _kv('File name', item.fileName),
                              _kv('Type', item.mime),
                              _kv('Size', '$kb KB'),
                              if (item.school.isNotEmpty) _kv('School', item.school),
                              if (item.meta != null)
                                ...item.meta!.entries.map((e) => _kv(e.key, '${e.value}')),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: RichText(
          text: TextSpan(
            text: '$k: ',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.white70,
              fontSize: 12.5,
              fontFamily: 'Roboto',
            ),
            children: [
              TextSpan(
                text: v,
                style: const TextStyle(
                  fontWeight: FontWeight.w400,
                  color: Colors.white,
                  fontSize: 12.5,
                  fontFamily: 'Roboto',
                ),
              ),
            ],
          ),
        ),
      );
}

// ====== BOTTOM NAV (history variant, matches your style) ======
class _FrostNavBarHistory extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _FrostNavBarHistory({required this.currentIndex, required this.onTap});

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
              _NavItemH(icon: Icons.home_rounded, index: 0, current: currentIndex, onTap: onTap),
              _NavItemH(icon: Icons.history_rounded, index: 1, current: currentIndex, onTap: onTap),
              _NavItemH(icon: Icons.settings_rounded, index: 2, current: currentIndex, onTap: onTap),
              _NavItemH(icon: Icons.person_rounded, index: 3, current: currentIndex, onTap: onTap),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItemH extends StatelessWidget {
  final IconData icon;
  final int index;
  final int current;
  final ValueChanged<int> onTap;
  const _NavItemH({required this.icon, required this.index, required this.current, required this.onTap});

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

// ===== Diagonal band (same shape) =====
class _TopLeftGapDiagonalClipperHistory extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(size.width * 0.89, 0);  // Move to the top-left corner
    path.lineTo(size.width, 0);         // Draw a line to the top-right corner
    path.lineTo(size.width * 0.89, size.height);  // Line down to bottom-right
    path.lineTo(0, size.height);        // Draw line to bottom-left
    path.close();  // Close the path
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
