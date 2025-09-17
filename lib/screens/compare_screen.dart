import 'dart:async';
import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

// API
import 'package:image_duplication_mobile_ui/api/api_client.dart';
import 'package:image_duplication_mobile_ui/api/api_result.dart';

// Theme utils
import 'package:image_duplication_mobile_ui/utils/colours.dart';
import 'package:image_duplication_mobile_ui/utils/constants.dart';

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

  // Server compare result (Django spec)
  double? _similarityPct;          // similarity_percentage (0-100 or 0-100-like)
  bool? _isDuplicate;              // is_duplicate
  String? _comparisonDetails;      // comparison_details

  // ===============================================================
  // PICKERS
  // ===============================================================

  /// GALLERY: device gallery only (no cloud/files UI)
  Future<void> _pickFromGallery() async {
    if (_isPicking) return;
    _isPicking = true;
    setState(() => _error = null);

    try {
      // iOS needs Photos permission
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

      final images = await _picker.pickMultiImage(imageQuality: 95);
      if (images.isEmpty) return;

      final newItems = images.map((x) => _PickedItem(
        name: _basename(x.name),
        path: x.path,
      )).toList();

      _addWithCap(newItems, sourceLabel: 'gallery');
    } catch (e) {
      setState(() => _error = 'Failed to pick from gallery: $e');
    } finally {
      _isPicking = false;
    }
  }

  /// CLOUD: system Files/SAF picker; then filter to cloud/drive sources only.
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

      final cloudOnly = <PlatformFile>[];
      for (final f in result.files) {
        if (f.path == null && (f.identifier == null || f.identifier!.isEmpty)) continue;

        if (Platform.isAndroid) {
          final id = f.identifier; // content://...
          if (id != null && id.isNotEmpty) {
            final ok = _isCloudAuthority(id);
            if (ok) cloudOnly.add(f);
          } else {
            // Some providers copy to a temp file; we skip if we cannot confirm cloud
          }
        } else {
          // iOS UIDocumentPicker typically surfaces iCloud/Files; accept
          cloudOnly.add(f);
        }
      }

      if (cloudOnly.isEmpty) {
        if (!mounted) return;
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
      )).toList();

      _addWithCap(newItems, sourceLabel: 'cloud');
    } catch (e) {
      setState(() => _error = 'Failed to pick from Cloud/Drive: $e');
    } finally {
      _isPicking = false;
    }
  }

  bool _isCloudAuthority(String identifierUri) {
    try {
      final u = Uri.parse(identifierUri);
      final auth = (u.authority ?? '').toLowerCase();

      const allowedAuthorities = <String>{
        'com.google.android.apps.docs.storage',
        'com.google.android.apps.docs',
        'com.google.android.apps.photos.content',
        'com.microsoft.skydrive.content',
        'com.microsoft.skydrive',
        'com.dropbox.android.fileprovider',
        'com.dropbox.android',
        'com.box.android.content',
        'com.box.android',
        'com.amazon.drive',
        'com.huawei.hidisk.fileprovider',
        'com.asus.filemanager.fileprovider',
        'com.mi.android.globalFileexplorer.myprovider',
        'com.sec.android.app.myfiles.sharedstorage',
      };

      const disallowedAuthorities = <String>{
        'com.android.providers.media.documents',
        'media'
      };

      if (disallowedAuthorities.contains(auth)) return false;
      if (allowedAuthorities.contains(auth)) return true;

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

  void _addWithCap(List<_PickedItem> candidates, {required String sourceLabel}) {
    if (candidates.isEmpty) return;

    final remaining = kMaxSelection - _picked.length;
    if (remaining <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You can select up to $kMaxSelection images only. Remove some to add more.')),
      );
      return;
    }

    final toAdd = candidates.take(remaining).toList();
    final trimmedCount = candidates.length - toAdd.length;

    setState(() {
      _picked.addAll(toAdd);
    });

    if (trimmedCount > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Only $kMaxSelection images allowed; added first $remaining from $sourceLabel.')),
      );
    }
  }

  // ===============================================================
  // COMPARE (REAL BACKEND)
  // ===============================================================
  Future<void> _compare() async {
    if (_picked.length != kMaxSelection) {
      setState(() => _error = 'Please select exactly $kMaxSelection images to compare.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _similarityPct = null;
      _isDuplicate = null;
      _comparisonDetails = null;
    });

    try {
      final api = context.read<ApiClient>();

      final img1 = File(_picked[0].path);
      final img2 = File(_picked[1].path);
      if (!img1.existsSync() || !img2.existsSync()) {
        throw Exception('Selected files were not found on disk.');
      }

      final result = await api.compareImages(image1: img1, image2: img2);

      if (result is ApiErr) {
        throw Exception(result.message);
      }

      // ApiOk
      dynamic body = (result as ApiOk).data;
      // The ApiClient already _unwraps to body['data'] when present.
      // But if the backend returns raw top-level keys, handle that too.

      if (body is Map<String, dynamic>) {
        final sim = body['similarity_percentage'];
        final dup = body['is_duplicate'];
        final det = body['comparison_details'];

        setState(() {
          _similarityPct = _asDouble(sim);
          _isDuplicate = (dup is bool) ? dup : null;
          _comparisonDetails = (det is String) ? det : (det?.toString());
        });
      } else {
        throw Exception('Unexpected response structure: $body');
      }
    } catch (e) {
      setState(() => _error = 'Comparison failed: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  static double? _asDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    final s = v.toString();
    return double.tryParse(s);
  }

  void _clearAll() {
    setState(() {
      _picked.clear();
      _similarityPct = null;
      _isDuplicate = null;
      _comparisonDetails = null;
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
                          'CONFIDENCE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            fontFamily: AppConst.fontPrimary,
                          ),
                        ),
                      ),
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
                              onTap: _busy ? null : _pickFromFilesProviders,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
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

                        if (_similarityPct != null || _isDuplicate != null || (_comparisonDetails != null && _comparisonDetails!.isNotEmpty)) ...[
                          const _SectionTitle('Results'),
                          const SizedBox(height: 8),

                          if (_similarityPct != null)
                            _ResultTile(
                              icon: Icons.percent_rounded,
                              title: 'Similarity',
                              trailing: Text(
                                '${_similarityPct!.toStringAsFixed(1)}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontFamily: AppConst.fontPrimary,
                                ),
                              ),
                            ),
                          if (_isDuplicate != null) ...[
                            const SizedBox(height: 8),
                            _ResultTile(
                              icon: Icons.copy_all_rounded,
                              title: 'Duplicate',
                              trailing: Text(
                                _isDuplicate! ? 'Yes' : 'No',
                                style: TextStyle(
                                  color: _isDuplicate! ? Colors.redAccent : Colors.greenAccent,
                                  fontSize: 16,
                                  fontFamily: AppConst.fontPrimary,
                                ),
                              ),
                            ),
                          ],
                          if (_comparisonDetails != null && _comparisonDetails!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _ResultTile(
                              icon: Icons.summarize_outlined,
                              title: 'Details',
                              subtitle: Text(
                                _comparisonDetails!,
                                style: const TextStyle(color: Colors.white70, fontSize: 12, fontFamily: AppConst.fontPrimary),
                              ),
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
}

/// ===============================================================
/// DATA MODELS (lightweight)
/// ===============================================================
class _PickedItem {
  final String name;
  final String path;
  _PickedItem({required this.name, required this.path});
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
