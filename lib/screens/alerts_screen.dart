// lib/screens/alerts_screen.dart
// ignore_for_file: deprecated_member_use

import 'dart:typed_data';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

// Adjust these imports to your paths
import '../utils/colours.dart';
import '../utils/routes.dart';

/// ─────────────────────────────────────────────────────────────────────────
/// Model
/// ─────────────────────────────────────────────────────────────────────────
class AlertItem {
  AlertItem({
    required this.id,
    required this.fileName,
    required this.mime,
    required this.sizeBytes,
    required this.uploadedAt,
    required this.school,
    this.bytes,
    this.isDuplicate = false,
    this.duplicate,
  });

  final String id;
  final String fileName;
  final String mime;
  final int sizeBytes;
  final DateTime uploadedAt;
  final String school;
  final Uint8List? bytes;
  final bool isDuplicate;
  final AlertItem? duplicate;

  AlertItem copyWith({
    String? id,
    String? fileName,
    String? mime,
    int? sizeBytes,
    DateTime? uploadedAt,
    String? school,
    Uint8List? bytes,
    bool? isDuplicate,
    AlertItem? duplicate,
  }) {
    return AlertItem(
      id: id ?? this.id,
      fileName: fileName ?? this.fileName,
      mime: mime ?? this.mime,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      school: school ?? this.school,
      bytes: bytes ?? this.bytes,
      isDuplicate: isDuplicate ?? this.isDuplicate,
      duplicate: duplicate ?? this.duplicate,
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────
/// Provider (fast & minimal)
/// ─────────────────────────────────────────────────────────────────────────
enum AlertsSort { name, dateAsc, dateDesc }

class AlertsProvider extends ChangeNotifier {
  AlertsProvider({List<AlertItem>? seed}) {
    if (seed != null) _items.addAll(seed);
  }

  final List<AlertItem> _items = <AlertItem>[
    // Seed examples (delete when wiring to backend)
    AlertItem(
      id: '1',
      fileName: 'Class1.jpg',
      mime: 'image/jpeg',
      sizeBytes: 248734,
      uploadedAt: DateTime.now().subtract(const Duration(hours: 2)),
      school: 'School 1',
      isDuplicate: true,
      duplicate: AlertItem(
        id: '2',
        fileName: 'Class1_duplicate.jpg',
        mime: 'image/jpeg',
        sizeBytes: 248734,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 2)),
        school: 'School 1',
      ),
    ),
    AlertItem(
      id: '3',
      fileName: 'Class2.png',
      mime: 'image/png',
      sizeBytes: 584001,
      uploadedAt: DateTime.now().subtract(const Duration(days: 1)),
      school: 'School 2',
      isDuplicate: false,
    ),
  ];

  AlertsSort _sort = AlertsSort.dateAsc;

  List<AlertItem> get items => List.unmodifiable(_items);
  AlertsSort get sort => _sort;

  set sort(AlertsSort s) {
    if (_sort != s) {
      _sort = s;
      notifyListeners();
    }
  }

  List<AlertItem> get duplicateItems {
    final list = _items.where((e) => e.isDuplicate).toList();
    list.sort((a, b) {
      switch (_sort) {
        case AlertsSort.name:
          return a.fileName.toLowerCase().compareTo(b.fileName.toLowerCase());
        case AlertsSort.dateDesc:
          return b.uploadedAt.compareTo(a.uploadedAt);
        case AlertsSort.dateAsc:
          return a.uploadedAt.compareTo(b.uploadedAt);
      }
    });
    return list;
  }

  void deleteById(String id) {
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  /// Call this from your comparison flow when a duplicate is detected.
  void reportDuplicate({required AlertItem original, required AlertItem duplicate}) {
    final marked = original.copyWith(isDuplicate: true, duplicate: duplicate);
    final idx = _items.indexWhere((e) => e.id == original.id);
    if (idx >= 0) {
      _items[idx] = marked;
    } else {
      _items.add(marked);
    }
    notifyListeners();
  }

  /// For future: reload from backend.
  Future<void> reload() async {
    // noop/demo
    await Future.delayed(const Duration(milliseconds: 300));
    notifyListeners();
  }
}

/// ─────────────────────────────────────────────────────────────────────────
/// Screen
/// ─────────────────────────────────────────────────────────────────────────
class AlertScreen extends StatelessWidget {
  const AlertScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AlertsProvider>();
    final size = MediaQuery.of(context).size;
    final df = DateFormat('dd MMM yyyy • hh:mm a');
    final duplicates = store.duplicateItems;

    return Scaffold(
      backgroundColor: AppColours.outerDark,
      body: Center(
        child: Container(
          width: size.width,
          height: size.height,
          decoration: BoxDecoration(
            color: AppColours.innerDark,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Stack(
            children: [
              ClipPath(
                clipper: _TopLeftGapDiagonalClipperAlert(),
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
                        IconButton(
                          onPressed: () {
                            // Pop if possible, otherwise route to home
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            } else {
                              Navigator.of(context).pushNamed(R.home);
                            }
                          },
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                        ),
                        const Expanded(
                          child: Text(
                            'ALERTS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (String selected) {
                            switch (selected) {
                              case 'Name':
                                store.sort = AlertsSort.name;
                                break;
                              case 'Newest':
                                store.sort = AlertsSort.dateDesc;
                                break;
                              case 'Date':
                              default:
                                store.sort = AlertsSort.dateAsc;
                                break;
                            }
                          },
                          icon: const Icon(Icons.sort, color: Colors.white),
                          color: AppColours.innerDark,
                          itemBuilder: (BuildContext context) {
                            return const [
                              PopupMenuItem<String>(
                                value: 'Name',
                                child: Text('Sort by Name', style: TextStyle(color: Colors.white)),
                              ),
                              PopupMenuItem<String>(
                                value: 'Date',
                                child: Text('Sort by Date', style: TextStyle(color: Colors.white)),
                              ),
                              PopupMenuItem<String>(
                                value: 'Newest',
                                child: Text('Sort by Newest', style: TextStyle(color: Colors.white)),
                              ),
                            ];
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // List
                  Expanded(
                    child: RefreshIndicator(
                      color: Colors.white,
                      backgroundColor: AppColours.innerDark,
                      onRefresh: () => context.read<AlertsProvider>().reload(),
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        itemCount: duplicates.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final it = duplicates[index];
                          return _AlertTile(
                            item: it,
                            dateText: df.format(it.uploadedAt),
                            onPreviewTap: () => _openFullScreen(context, it),
                            onTap: () {}, // hook expand if needed
                            onMenu: (sel) {
                              if (sel == 'open') _openFullScreen(context, it);
                              if (sel == 'delete') {
                                context.read<AlertsProvider>().deleteById(it.id);
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(const SnackBar(content: Text('Deleted')));
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  // Footer
                  Center(
                    child: IntrinsicWidth(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(height: 1.5, color: Colors.white24),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/punjab_emblem.png',
                                width: 60,
                                height: 60,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.eco_outlined, color: Colors.white70, size: 32),
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    'Govt. of Punjab',
                                    style: TextStyle(
                                      color: Color(0xFFEFEBEA),
                                      fontSize: 22,
                                      fontFamily: 'Roboto',
                                    ),
                                  ),
                                  Text(
                                    'Punjab',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w500,
                                      fontFamily: 'Roboto',
                                    ),
                                  ),
                                ],
                              )
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openFullScreen(BuildContext context, AlertItem it) {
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
              Align(
                alignment: Alignment.center,
                child: SingleChildScrollView(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      border: Border.all(color: Colors.white24),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Original Image: ${it.fileName}',
                            style: const TextStyle(color: Colors.white, fontSize: 16)),
                        AspectRatio(
                          aspectRatio: 3 / 4,
                          child: it.bytes != null
                              ? Image.memory(it.bytes!, fit: BoxFit.contain)
                              : const Center(child: Icon(Icons.image, color: Colors.white70, size: 64)),
                        ),
                        const SizedBox(height: 16),
                        if (it.duplicate != null) ...[
                          Text('Duplicate Image: ${it.duplicate!.fileName}',
                              style: const TextStyle(color: Colors.white, fontSize: 16)),
                          AspectRatio(
                            aspectRatio: 3 / 4,
                            child: it.duplicate!.bytes != null
                                ? Image.memory(it.duplicate!.bytes!, fit: BoxFit.contain)
                                : const Center(child: Icon(Icons.image, color: Colors.white70, size: 64)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ─────────────────────────────────────────────────────────────────────────
/// Tiles & utilities
/// ─────────────────────────────────────────────────────────────────────────
class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.item,
    required this.dateText,
    required this.onTap,
    required this.onPreviewTap,
    required this.onMenu,
  });

  final AlertItem item;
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
              color: item.isDuplicate ? Colors.red.withOpacity(0.12) : Colors.white.withOpacity(0.12),
              border: Border.all(color: Colors.white24),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    // Thumbnail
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
                    // Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 15)),
                          const SizedBox(height: 2),
                          Text(
                            '$dateText • ${item.mime} • $kb KB',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Menu
                    PopupMenuButton<String>(
                      color: const Color(0xFF2A2F2B),
                      onSelected: onMenu,
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'open', child: Text('Open', style: TextStyle(color: Colors.white))),
                        PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.white))),
                      ],
                      icon: const Icon(Icons.more_vert_rounded, color: Colors.white70),
                    ),
                  ],
                ),
                if (item.duplicate != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text("Duplicate found!", style: TextStyle(color: Colors.white70, fontSize: 14)),
                      const SizedBox(width: 6),
                      TextButton.icon(
                        onPressed: onPreviewTap,
                        icon: const Icon(Icons.open_in_new, color: Colors.white, size: 18),
                        label: const Text('View', style: TextStyle(color: Colors.white)),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
}

class _TopLeftGapDiagonalClipperAlert extends CustomClipper<Path> {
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
