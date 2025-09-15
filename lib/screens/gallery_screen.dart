import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  File? _image; // Selected image
  final ImagePicker _picker = ImagePicker();

  bool _hasUsablePermission = false; // iOS: granted/limited; Android: always true

  @override
  void initState() {
    super.initState();
    _initPermissionsAndPick(auto: true);
  }

  /// If [auto] is true → pick image immediately after permission check.
  Future<void> _initPermissionsAndPick({bool auto = false}) async {
    final ok = await _ensurePhotoPermission();
    if (!ok) {
      if (!mounted) return;
      _showPermissionDeniedDialog();
      return;
    }
    if (mounted) {
      setState(() => _hasUsablePermission = true);
    }
    if (auto) {
      await _pickImage();
    }
  }

  /// Platform-correct permission logic:
  /// - iOS: request Photos (granted or limited are both usable).
  /// - Android 13+ (API 33+): no runtime permission is required (system Photo Picker).
  /// - Android ≤ 32 (optional): request storage if you want a visible permission in Settings.
  Future<bool> _ensurePhotoPermission() async {
    try {
      if (Platform.isIOS) {
        final status = await Permission.photos.status;
        if (_isUsablePhotosStatus(status)) return true;
        final req = await Permission.photos.request();
        return _isUsablePhotosStatus(req);
      }

      if (Platform.isAndroid) {
        // Modern, recommended path:
        // Android 13+ uses the system Photo Picker → no persistent permission exists.
        // We simply return true and let image_picker open the picker.
        return true;

        // ---- Optional legacy handling for Android ≤ 12L (API 32−) ----
        // If you explicitly want a visible “Files and media” permission in Settings,
        // uncomment the block below AND add READ_EXTERNAL_STORAGE with maxSdkVersion=32
        // in AndroidManifest.xml. Otherwise, keep the modern behavior above.
        //
        // final storage = await Permission.storage.status;
        // if (storage.isGranted) return true;
        // final req = await Permission.storage.request();
        // return req.isGranted;
      }

      // Other platforms (web/desktop): allow by default
      return true;
    } catch (_) {
      // Fail-open to allow the picker to try; you can tighten if desired.
      return true;
    }
  }

  bool _isUsablePhotosStatus(PermissionStatus s) => s.isGranted || s.isLimited;

  Future<void> _pickImage() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
    if (!mounted) return;
    if (picked != null) {
      setState(() => _image = File(picked.path));
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Permission Required'),
        content: Text(
          Platform.isIOS
              ? 'This feature needs access to your Photos. Please enable Photos permission in Settings.'
              : 'On Android, no persistent “Photos/Media” permission is required. Please try picking an image again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
          if (Platform.isIOS)
            TextButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
        ],
      ),
    );
  }

  void _uploadImage() {
    if (_image == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No image selected')),
      );
      return;
    }
    // TODO: integrate real upload flow
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Uploading the image...')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isIOS = Platform.isIOS;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Gallery',
          style: TextStyle(
            fontFamily: 'RAKAS',
            color: Color.fromARGB(255, 233, 228, 228),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color.fromARGB(255, 99, 117, 100), Color.fromARGB(255, 6, 101, 11)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color.fromARGB(0, 4, 87, 7), Color.fromARGB(255, 2, 40, 5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: (!_hasUsablePermission)
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isIOS
                          ? 'Photos permission is required'
                          : 'Select images using the system photo picker',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    GlassyButton(
                      onPressed: () => _initPermissionsAndPick(auto: true),
                      text: isIOS ? 'Enable Photos Access' : 'Open Photo Picker',
                    ),
                  ],
                )
              : (_image == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('No image selected', style: TextStyle(color: Colors.white, fontSize: 18)),
                        const SizedBox(height: 20),
                        // Re-open picker
                        GlassyButton(onPressed: _pickImage, text: isIOS ? 'Pick from Photos' : 'Pick from Gallery'),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.file(_image!, height: 300, width: 300, fit: BoxFit.cover),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            GlassyButton(
                              onPressed: () => setState(() => _image = null),
                              text: 'Cancel',
                            ),
                            const SizedBox(width: 16),
                            GlassyButton(onPressed: _uploadImage, text: 'Upload'),
                          ],
                        ),
                        const SizedBox(height: 20),
                        GlassyButton(onPressed: _pickImage, text: isIOS ? 'Pick Another Photo' : 'Pick Another Image'),
                      ],
                    )),
        ),
      ),
    );
  }
}

class GlassyButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String text;
  const GlassyButton({super.key, required this.onPressed, required this.text});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            side: const BorderSide(color: Colors.white, width: 2),
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
          ),
          child: Text(text, style: const TextStyle(color: Colors.white, fontFamily: 'RAKAS')),
        ),
      ),
    );
  }
}
