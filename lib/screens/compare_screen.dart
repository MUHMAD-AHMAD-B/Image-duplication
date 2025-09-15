import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

// Theme utils
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/constants.dart';

/// ===============================================================
/// CONFIGURATION
/// ===============================================================
const bool kUseMockApi = true;
const String kBaseUrl = "https://YOUR_BACKEND_HOST"; // used only if kUseMockApi=false
const String kComparePath = "/api/compare";          // used only if kUseMockApi=false

/// Selection constraints
const int kMaxSelection = 2;

class ComparisonScreen extends StatefulWidget {
  const ComparisonScreen({super.key});

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  final _picker = ImagePicker();
  final List<_PickedItem> _picked = [];
  bool _busy = false;
  String? _error;

  // Prevent double-opening pickers
  bool _isPicking = false;

  // Results
  int? _headCount;
  List<_DuplicateGroup> _duplicates = [];
  List<_MatchGroup> _matches = [];
  List<String> _nonDuplicates = [];
  Map<String, dynamic> _metaSummary = {};

  // Optional auth token if you add auth later.
  String? _authToken;

  // ===============================================================
  // PICKERS
  // ===============================================================

  /// GALLERY: device gallery only (no cloud/files UI)
  Future<void> _pickFromGallery() async {
    if (_isPicking) return;
    _isPicking = true;
    setState(() => _error = null);

    try {
      // iOS needs Photos permission for gallery
      if (Platform.isIOS) {
        final status = await Permission.photos.status;
        if (!(status.isGranted || status.isLimited)) {
          final req = await Permission.photos.request();
          if (!(req.isGranted || req.isLimited)) {
            setState(() => _error = 'Photo access denied. Please allow permission in Settings.');
            return;
          }
        }
      }

      // Classic gallery (images only). This will NOT open the documents/cloud picker.
      final images = await _picker.pickMultiImage(imageQuality: 95);
      if (images.isEmpty) return;

      final newItems = images.map((x) => _PickedItem(
        name: _basename(x.name),
        path: x.path,
        bytesLength: null,
      )).toList();

      _addWithCap(newItems, sourceLabel: 'gallery');
    } catch (e) {
      setState(() => _error = 'Failed to pick from gallery: $e');
    } finally {
      _isPicking = false;
    }
  }

  /// CLOUD: open system Files/SAF picker; then **filter** to cloud/drive sources only.
  Future<void> _pickFromFilesProviders() async {
    if (_isPicking) return;
    _isPicking = true;
    setState(() => _error = null);

    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['jpg','jpeg','png','webp','heic','heif'],
        withData: false,
        dialogTitle: 'Select up to $kMaxSelection images from Drive/Cloud',
      );
      if (result == null) return;

      // On Android, PlatformFile.identifier is often a content:// URI.
      // We filter to known cloud authorities and reject MediaStore/Gallery.
      final cloudOnly = <PlatformFile>[];
      for (final f in result.files) {
        // If no path and no identifier: skip
        if (f.path == null && (f.identifier == null || f.identifier!.isEmpty)) continue;

        if (Platform.isAndroid) {
          final id = f.identifier; // e.g., content://com.google.android.apps.docs.storage/...
          if (id != null && id.isNotEmpty) {
            final ok = _isCloudAuthority(id);
            if (ok) cloudOnly.add(f);
          } else {
            // Some providers copy to a temp file and drop the identifier; treat as not cloud
          }
        } else {
          // iOS UIDocumentPicker typically surfaces iCloud/Files; accept
          cloudOnly.add(f);
        }
      }

      if (cloudOnly.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select from Drive/OneDrive/Dropbox/iCloud (not from device gallery).'),
          ),
        );
        return;
      }

      final newItems = cloudOnly.where((f) => f.path != null).map((f) => _PickedItem(
        name: _basename(f.name),
        path: f.path!,
        bytesLength: f.size,
      )).toList();

      _addWithCap(newItems, sourceLabel: 'cloud');
    } catch (e) {
      setState(() => _error = 'Failed to pick from Cloud/Drive: $e');
    } finally {
      _isPicking = false;
    }
  }

  /// Decide if the identifier URI belongs to a cloud/drive provider (Android).
  bool _isCloudAuthority(String identifierUri) {
    try {
      final u = Uri.parse(identifierUri);
      final auth = (u.authority ?? '').toLowerCase();

      // Common cloud providers on Android SAF
      const allowedAuthorities = <String>{
        // Google Drive
        'com.google.android.apps.docs.storage',
        'com.google.android.apps.docs',
        // Google Photos (cloud-backed; excludes local MediaStore)
        'com.google.android.apps.photos.content',
        // Microsoft OneDrive
        'com.microsoft.skydrive.content',
        'com.microsoft.skydrive',
        // Dropbox
        'com.dropbox.android.fileprovider',
        'com.dropbox.android',
        // Box
        'com.box.android.content',
        'com.box.android',
        // Amazon Drive (older)
        'com.amazon.drive',
        // Generic documents providers from OEM cloud services (extend as needed)
        'com.huawei.hidisk.fileprovider',
        'com.asus.filemanager.fileprovider',
        'com.mi.android.globalFileexplorer.myprovider',
        // Samsung Cloud Drive via MyFiles may proxy; allow MyFiles provider
        'com.sec.android.app.myfiles.sharedstorage',
        // Downloads provider (optional): uncomment if you also want to allow it
        // 'com.android.providers.downloads.documents',
      };

      // Explicitly reject MediaStore/gallery providers
      const disallowedAuthorities = <String>{
        'com.android.providers.media.documents',
        'media' // rare shorthand
      };

      if (disallowedAuthorities.contains(auth)) return false;

      // If authority matches known cloud providers, accept
      if (allowedAuthorities.contains(auth)) return true;

      // Heuristic: many cloud providers include 'docs', 'drive', 'box', 'dropbox', 'onedrive', 'photos'
      if (auth.contains('docs') ||
          auth.contains('drive') ||
          auth.contains('onedrive') ||
          auth.contains('dropbox') ||
          auth.contains('box') ||
          auth.contains('photos')) {
        return true;
      }

      return false;
    } catch (_) {
      return false;
    }
  }

  /// Add items while enforcing the global cap of kMaxSelection.
  void _addWithCap(List<_PickedItem> candidates, {required String sourceLabel}) {
    if (candidates.isEmpty) return;

    final remaining = kMaxSelection - _picked.length;
    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You can select up to $kMaxSelection images only. Remove some to add more.')),
      );
      return;
    }

    // If more than remaining, trim and inform
    final toAdd = candidates.take(remaining).toList();
    final trimmedCount = candidates.length - toAdd.length;

    setState(() {
      _picked.addAll(toAdd);
    });

    if (trimmedCount > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Only $kMaxSelection images allowed; added first $remaining from $sourceLabel.')),
      );
    }
  }

  // ===============================================================
  // COMPARE (MOCK or REAL)
  // ===============================================================
  Future<void> _compare() async {
    if (_picked.length != kMaxSelection) {
      setState(() => _error = 'Please select exactly $kMaxSelection images to compare.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _headCount = null;
      _duplicates = [];
      _matches = [];
      _nonDuplicates = [];
      _metaSummary = {};
    });

    try {
      final String jsonStr = kUseMockApi
          ? await _MockComparisonService.compare(_picked)
          : await _RealComparisonService.compare(
              picked: _picked,
              baseUrl: kBaseUrl,
              path: kComparePath,
              token: _authToken,
            );

      final parsed = _ComparisonParser.parse(jsonStr);
      setState(() {
        _headCount = parsed.headCount;
        _duplicates = parsed.duplicates;
        _matches = parsed.matches;
        _nonDuplicates = parsed.nonDuplicates;
        _metaSummary = parsed.metaSummary;
      });
    } catch (e) {
      setState(() => _error = 'Comparison failed: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  void _clearAll() {
    setState(() {
      _picked.clear();
      _headCount = null;
      _duplicates = [];
      _matches = [];
      _nonDuplicates = [];
      _metaSummary = {};
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColours.outerDark,
      body: SafeArea(
        top: true,
        bottom: false,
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
                  padding: const EdgeInsets.fromLTRB(16, 12, 0, 0),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'COMPARISON',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            fontFamily: AppConst.fontPrimary,
                          ),
                        ),
                      ),
                      // Punjab Government logo
                      Image.asset(
                        "assets/punjab_emblem.png",
                        width: 52,
                        height: 36,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.eco_outlined,
                          color: Colors.white70,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ===== Action Bar =====
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      // Row 1: Gallery & Cloud on SAME LEVEL (equal width)
                      Row(
                        children: [
                          Expanded(
                            child: _GlassButton(
                              label: 'Gallery',
                              icon: Icons.photo_library_outlined,
                              onTap: _busy ? null : _pickFromGallery,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _GlassButton(
                              label: 'Pick from Cloud',
                              icon: Icons.cloud_upload_outlined,
                              onTap: _busy ? null : _pickFromFilesProviders, // SAF/Files only + filter
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      // Row 2: Clear & Compare
                      Row(
                        children: [
                          Expanded(
                            child: _GlassButton(
                              label: 'Clear',
                              icon: Icons.clear_all_rounded,
                              onTap: _picked.isEmpty || _busy ? null : _clearAll,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PrimaryButton(
                              label: _busy ? 'Comparing…' : 'Compare',
                              icon: Icons.play_arrow_rounded,
                              onTap: (_picked.length == kMaxSelection && !_busy) ? _compare : null,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ===== Body (scrollable) =====
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomInset),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_error != null) ...[
                          _ErrorBanner(message: _error!),
                          const SizedBox(height: 12),
                        ],

                        Row(
                          children: [
                            const Icon(Icons.info_outline, size: 16, color: Colors.white70),
                            const SizedBox(width: 6),
                            Text(
                              'Select exactly $kMaxSelection images. Selected: ${_picked.length}/$kMaxSelection',
                              style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: AppConst.fontPrimary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        if (_picked.isNotEmpty) ...[
                          const _SectionTitle('Selected Images'),
                          const SizedBox(height: 8),
                          _ThumbGrid(items: _picked),
                          const SizedBox(height: 16),
                        ],

                        if (_headCount != null ||
                            _duplicates.isNotEmpty ||
                            _matches.isNotEmpty ||
                            _nonDuplicates.isNotEmpty ||
                            _metaSummary.isNotEmpty) ...[
                          const _SectionTitle('Results'),
                          const SizedBox(height: 8),

                          if (_headCount != null)
                            _ResultTile(
                              icon: Icons.groups_2_rounded,
                              title: 'Head Count',
                              trailing: Text(
                                '$_headCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontFamily: AppConst.fontPrimary,
                                ),
                              ),
                            ),
                          if (_metaSummary.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _ResultTile(
                              icon: Icons.summarize_outlined,
                              title: 'Metadata Summary',
                              subtitle: _prettyMap(_metaSummary),
                            ),
                          ],
                          if (_duplicates.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const _SubHeader('Duplicate Groups (hashing)'),
                            const SizedBox(height: 8),
                            for (final g in _duplicates)
                              _GroupCard(
                                title: 'Hash: ${g.hash}',
                                files: g.files,
                                icon: Icons.copy_all_rounded,
                              ),
                          ],
                          if (_matches.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const _SubHeader('Similarity Matches (meta + hash fusion)'),
                            const SizedBox(height: 8),
                            for (final g in _matches)
                              _GroupCard(
                                title: 'Group ${g.groupId} • sim: ${(g.similarity * 100).toStringAsFixed(1)}%',
                                files: g.files,
                                icon: Icons.link_rounded,
                              ),
                          ],
                          if (_nonDuplicates.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            const _SubHeader('Non-duplicates'),
                            const SizedBox(height: 8),
                            _GroupCard(
                              title: 'Unique Files',
                              files: _nonDuplicates,
                              icon: Icons.check_circle_outline_rounded,
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),

            if (_busy)
              Container(
                color: Colors.black.withOpacity(0.35),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  // ====== helpers ======
  static String _basename(String nameOrPath) {
    final s = nameOrPath.replaceAll('\\', '/');
    final i = s.lastIndexOf('/');
    return i >= 0 ? s.substring(i + 1) : s;
  }

  static Widget _prettyMap(Map<String, dynamic> m) {
    return Text(
      _formatMap(m),
      style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: AppConst.fontPrimary),
    );
  }

  static String _formatMap(Map<String, dynamic> m, {int indent = 0}) {
    final pad = '  ' * indent;
    final buf = StringBuffer();
    m.forEach((k, v) {
      if (v is Map<String, dynamic>) {
        buf.writeln('$pad$k:');
        buf.write(_formatMap(v, indent: indent + 1));
      } else {
        buf.writeln('$pad$k: $v');
      }
    });
    return buf.toString().trimRight();
  }
}

/// ===============================================================
/// DATA MODELS & PARSER
/// ===============================================================
class _PickedItem {
  final String name;
  final String path;
  final int? bytesLength;
  _PickedItem({required this.name, required this.path, this.bytesLength});
}

class _DuplicateGroup {
  final List<String> files;
  final String hash;
  _DuplicateGroup({required this.files, required this.hash});
}

class _MatchGroup {
  final int groupId;
  final List<String> files;
  final double similarity;
  _MatchGroup({required this.groupId, required this.files, required this.similarity});
}

class _ComparisonResult {
  final int? headCount;
  final List<_DuplicateGroup> duplicates;
  final List<_MatchGroup> matches;
  final List<String> nonDuplicates;
  final Map<String, dynamic> metaSummary;

  _ComparisonResult({
    required this.headCount,
    required this.duplicates,
    required this.matches,
    required this.nonDuplicates,
    required this.metaSummary,
  });
}

class _ComparisonParser {
  static _ComparisonResult parse(String jsonStr) {
    final data = json.decode(jsonStr) as Map<String, dynamic>;

    final head = data['head_count'];
    final dups = <_DuplicateGroup>[];
    final mats = <_MatchGroup>[];
    final nondups = <String>[];
    final meta = <String, dynamic>{};

    if (data['duplicates'] is List) {
      for (final g in (data['duplicates'] as List)) {
        if (g is Map) {
          dups.add(_DuplicateGroup(
            files: (g['files'] as List?)?.map((e) => '$e').toList() ?? const [],
            hash: '${g['hash'] ?? ''}',
          ));
        }
      }
    }
    if (data['matches'] is List) {
      for (final g in (data['matches'] as List)) {
        if (g is Map) {
          mats.add(_MatchGroup(
            groupId: (g['group_id'] is num) ? (g['group_id'] as num).toInt() : 0,
            files: (g['files'] as List?)?.map((e) => '$e').toList() ?? const [],
            similarity: (g['similarity'] is num) ? (g['similarity'] as num).toDouble() : 0.0,
          ));
        }
      }
    }
    if (data['non_duplicates'] is List) {
      nondups.addAll((data['non_duplicates'] as List).map((e) => '$e'));
    }
    if (data['meta_summary'] is Map) {
      (data['meta_summary'] as Map).forEach((k, v) => meta['$k'] = v);
    }

    return _ComparisonResult(
      headCount: (head is num) ? head.toInt() : null,
      duplicates: dups,
      matches: mats,
      nonDuplicates: nondups,
      metaSummary: meta,
    );
  }
}

/// ===============================================================
/// MOCK SERVICE (no backend required)
/// ===============================================================
class _MockComparisonService {
  static Future<String> compare(List<_PickedItem> picked) async {
    await Future<void>.delayed(const Duration(seconds: 2));

    final names = picked.map((e) => e.name).toList();

    final duplicates = <Map<String, dynamic>>[];
    final matches = <Map<String, dynamic>>[];
    final nonDuplicates = <String>[];
    final metaSummary = <String, dynamic>{
      "total": names.length,
      "by_extension": _groupByExtension(names),
      "notes": "Dummy meta summary (mock). Replace with real EXIF when backend is ready."
    };

    final Map<String, List<String>> byPrefix = {};
    for (final n in names) {
      final p = n.contains('_') ? n.split('_').first : n.split('.').first;
      byPrefix.putIfAbsent(p, () => []).add(n);
    }

    int groupId = 1;
    byPrefix.forEach((k, list) {
      if (list.length >= 2) {
        duplicates.add({
          "files": list,
          "hash": "hash_${k.hashCode.abs().toRadixString(16)}",
        });
        matches.add({
          "group_id": groupId++,
          "files": list,
          "similarity": 0.85,
        });
      } else {
        nonDuplicates.add(list.first);
      }
    });

    final headCount = (names.length - (duplicates.length));

    final response = {
      "head_count": headCount,
      "duplicates": duplicates,
      "matches": matches,
      "non_duplicates": nonDuplicates,
      "meta_summary": metaSummary,
    };

    return json.encode(response);
  }

  static Map<String, int> _groupByExtension(List<String> names) {
    final m = <String, int>{};
    for (final n in names) {
      final ext = n.contains('.') ? n.split('.').last.toLowerCase() : 'none';
      m[ext] = (m[ext] ?? 0) + 1;
    }
    return m;
  }
}

/// ===============================================================
/// REAL SERVICE (fill when backend exists)
/// ===============================================================
class _RealComparisonService {
  static Future<String> compare({
    required List<_PickedItem> picked,
    required String baseUrl,
    required String path,
    String? token,
  }) async {
    final uri = Uri.parse("$baseUrl$path");
    final req = http.MultipartRequest('POST', uri);

    // Headers
    req.headers['Accept'] = 'application/json';
    if (token != null) req.headers['Authorization'] = 'Bearer $token';

    for (final item in picked) {
      final file = File(item.path);
      if (!file.existsSync()) continue;
      final stream = http.ByteStream(file.openRead());
      final length = await file.length();

      req.files.add(http.MultipartFile(
        'files[]',
        stream,
        length,
        filename: item.name,
      ));
    }

    final resp = await req.send();
    final body = await resp.stream.bytesToString();
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return body;
    } else {
      throw Exception('Server error ${resp.statusCode}: $body');
    }
  }
}

/// ===============================================================
/// UI WIDGETS
/// ===============================================================
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white70,
        fontSize: 14,
        fontFamily: AppConst.fontPrimary,
      ),
    );
  }
}

class _SubHeader extends StatelessWidget {
  const _SubHeader(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        fontFamily: AppConst.fontPrimary,
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThumbGrid extends StatelessWidget {
  const _ThumbGrid({required this.items});
  final List<_PickedItem> items;

  @override
  Widget build(BuildContext context) {
    final cross = MediaQuery.of(context).size.width > 600 ? 4 : 3;
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cross,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemBuilder: (_, i) {
        final it = items[i];
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.file(
                File(it.path),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.white12,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image_outlined, color: Colors.white54),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  color: Colors.black45,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  child: Text(
                    it.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontFamily: AppConst.fontPrimary),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.title, required this.files, required this.icon});
  final String title;
  final List<String> files;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  fontFamily: AppConst.fontPrimary,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          ...files.map(
            (f) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.5),
              child: Text(
                '• $f',
                style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: AppConst.fontPrimary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.icon, required this.title, this.subtitle, this.trailing});
  final IconData icon;
  final String title;
  final Widget? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Row(
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    fontFamily: AppConst.fontPrimary),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  DefaultTextStyle.merge(
                    style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: AppConst.fontPrimary),
                    child: subtitle!,
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.label, required this.icon, this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(enabled ? 0.12 : 0.06),
              border: Border.all(color: Colors.white24),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.icon, this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: Colors.white),
      label: Text(label, style: const TextStyle(color: Colors.white, fontFamily: AppConst.fontPrimary)),
      style: ElevatedButton.styleFrom(
        backgroundColor: enabled ? AppColours.accent.withOpacity(0.9) : Colors.white24,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            border: Border.all(color: Colors.white24),
            borderRadius: BorderRadius.circular(16),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Diagonal accent (same look as other pages)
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
