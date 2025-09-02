import 'dart:typed_data';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:image_duplication_mobile_ui/utils/colours.dart';

import 'package:image_duplication_mobile_ui/utils/routes.dart';

import 'package:intl/intl.dart';

class AlertScreen extends StatefulWidget {
  const AlertScreen({super.key});

  @override
  State<AlertScreen> createState() => _AlertScreenState();
}

class _AlertScreenState extends State<AlertScreen> {

  String _sortCriteria = 'Date'; // Sort by default

  // Only show items marked as duplicate
  final _items = <_AlertItem>[
    _AlertItem(
      id: '1',
      fileName: 'Class1.jpg',
      bytes: null,
      mime: 'image/jpeg',
      sizeBytes: 248734,
      uploadedAt: DateTime.now().subtract(const Duration(hours: 2)),
      school: 'School 1',
      isDuplicate: true,
      duplicate: _AlertItem(
        id: '2',
        fileName: 'Class1_duplicate.jpg',
        bytes: null,
        mime: 'image/jpeg',
        sizeBytes: 248734,
        uploadedAt: DateTime.now().subtract(const Duration(hours: 2)),
        school: 'School 1',
        isDuplicate: false,
      ),
    ),
    _AlertItem(
      id: '2',
      fileName: 'Class2.png',
      bytes: null,
      mime: 'image/png',
      sizeBytes: 584001,
      uploadedAt: DateTime.now().subtract(const Duration(days: 1)),
      school: 'School 2',
      isDuplicate: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final df = DateFormat('dd MMM yyyy • hh:mm a');

    // Filter out non-duplicate items and sort by selected criteria
    final duplicateItems = _items.where((item) => item.isDuplicate).toList();
    duplicateItems.sort((a, b) {
      if (_sortCriteria == 'Date') {
        return a.uploadedAt.compareTo(b.uploadedAt);
      } else {
        return b.uploadedAt.compareTo(a.uploadedAt);
      }
    });

    return Scaffold(
      backgroundColor: AppColours.outerDark,
      body: SafeArea(
        child: Center(
          child: Container(
            width: size.width < 420 ? size.width * 0.88 : 360,
            height: size.height * 0.92,
            decoration: BoxDecoration(
              color: AppColours.innerDark,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              children: [
                // diagonal accent
                ClipPath(
                  clipper: _TopLeftGapDiagonalClipperAlert(),
                  child: Container(color: AppColours.accent),
                ),
                Column(
                  children: [
                    // Header with sort options and back button
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 16, 20, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconButton(
                            onPressed: () {
                              Navigator.of(context).pushNamed(R.home);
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
                          Row(
                            children: [
                              PopupMenuButton<String>(
                                onSelected: (String selected) {
                                  setState(() {
                                    _sortCriteria = selected;
                                  });
                                },
                                icon: Icon(
                                  Icons.sort,
                                  color: AppColours.white, // Button icon color
                                ),
                                color: AppColours.innerDark, // Dropdown background color
                                itemBuilder: (BuildContext context) {
                                  return ['Name', 'Date', 'Newest'].map((String value) {
                                    return PopupMenuItem<String>(
                                      value: value,
                                      child: Text('Sort by $value', style: TextStyle(color: Colors.white)),
                                    );
                                  }).toList();
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    // List with duplicates marked
                    Expanded(
                      child: RefreshIndicator(
                        color: Colors.white,
                        backgroundColor: AppColours.innerDark,
                        onRefresh: () async {
                          await Future.delayed(const Duration(milliseconds: 700));
                          setState(() {});
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          itemCount: duplicateItems.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final it = duplicateItems[index];
                            return _AlertTile(
                              item: it,
                              dateText: df.format(it.uploadedAt),
                              onPreviewTap: () => _openFullScreen(it),
                              onTap: () => setState(() => it.expanded = !it.expanded),
                              onMenu: (sel) {
                                if (sel == 'open') _openFullScreen(it);
                                if (sel == 'delete') {
                                  setState(() => duplicateItems.removeAt(index));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Deleted')),
                                  );
                                }
                              },
                            );
                          },
                        ),
                      ),
                    ),
                    // Footer - Punjab Government Text and Logo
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
                                  errorBuilder: (_, __, ___) => const Icon(Icons.eco_outlined, color: Colors.white70, size: 32),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text(
                                      'Govt. of Punjab',
                                      style: TextStyle(
                                        color: Color.fromARGB(255, 239, 235, 235),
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
      ),
    );
  }

  void _openFullScreen(_AlertItem it) {
    // Open full-screen image preview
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlertItem {
  _AlertItem({
    required this.id,
    required this.fileName,
    required this.mime,
    required this.sizeBytes,
    required this.uploadedAt,
    required this.school,
    this.bytes,
    this.isDuplicate = false,
    this.duplicate, // New field for duplicate image
  });

  final String id;
  final String fileName;
  final String mime;
  final int sizeBytes;
  final DateTime uploadedAt;
  final String school;
  final Uint8List? bytes;
  final bool isDuplicate;
  final _AlertItem? duplicate; // Store duplicate details (if any)
  bool expanded = false;
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.item,
    required this.dateText,
    required this.onTap,
    required this.onPreviewTap,
    required this.onMenu,
  });

  final _AlertItem item;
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
                    // File Info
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
                            '$dateText • ${item.mime} • ${kb} KB',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // More Options Menu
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
                  // Display duplicate image details when available
                  Row(
                    children: [
                      const Text("Duplicate found!", style: TextStyle(color: Colors.white70, fontSize: 14)),
                      IconButton(
                        onPressed: () => _openDuplicateImages(context, item),
                        icon: const Icon(Icons.open_in_new, color: Colors.white),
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

  void _openDuplicateImages(BuildContext context, _AlertItem item) {
    // Open duplicate images full-screen with their details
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
              SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    border: Border.all(color: Colors.white24),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text('Original Image: ${item.fileName}', style: const TextStyle(color: Colors.white, fontSize: 16)),
                      AspectRatio(
                        aspectRatio: 3 / 4,
                        child: item.bytes != null
                            ? Image.memory(item.bytes!, fit: BoxFit.contain)
                            : const Center(child: Icon(Icons.image, color: Colors.white70, size: 64)),
                      ),
                      const SizedBox(height: 16),
                      if (item.duplicate != null) ...[
                        Text('Duplicate Image: ${item.duplicate!.fileName}', style: const TextStyle(color: Colors.white, fontSize: 16)),
                        AspectRatio(
                          aspectRatio: 3 / 4,
                          child: item.duplicate!.bytes != null
                              ? Image.memory(item.duplicate!.bytes!, fit: BoxFit.contain)
                              : const Center(child: Icon(Icons.image, color: Colors.white70, size: 64)),
                        ),
                      ],
                      const SizedBox(height: 16),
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
            ],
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
    path.moveTo(size.width * 0.89, 0);  // Move to the top-left corner
    path.lineTo(size.width, 0);         // Draw a line to the top-right corner
    path.lineTo(size.width * 0.89, size.height);  // Line down to bottom-right
    path.lineTo(-20, size.height);        // Draw line to bottom-left
    path.close();  // Close the path
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
