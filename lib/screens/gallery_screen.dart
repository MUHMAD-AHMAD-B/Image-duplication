// lib/screens/gallery_screen.dart
// ignore_for_file: use_build_context_synchronously

import 'dart:io';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:image_duplication_mobile_ui/state_management/user_provider.dart';
import 'package:image_duplication_mobile_ui/api/api_client.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';
import 'package:image_duplication_mobile_ui/api/api_result.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});
  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  File? _image; // Selected image
  final ImagePicker _picker = ImagePicker();

  bool _hasUsablePermission = false; // iOS: granted/limited; Android: always true
  bool _uploading = false;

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
  /// - Android ≤ 32: optional storage permission (kept disabled by default).
  Future<bool> _ensurePhotoPermission() async {
    try {
      if (Platform.isIOS) {
        final status = await Permission.photos.status;
        if (_isUsablePhotosStatus(status)) return true;
        final req = await Permission.photos.request();
        return _isUsablePhotosStatus(req);
      }
      if (Platform.isAndroid) {
        // Android 13+ uses system photo picker; image_picker handles it.
        return true;
      }
      return true;
    } catch (_) {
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

  Future<int?> _askAttendance() async {
    final ctrl = TextEditingController(text: '0');
    return showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enter Expected Attendance'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'e.g., 30'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              Navigator.pop(ctx, v);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadImage() async {
    if (_image == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No image selected')),
      );
      return;
    }

    final attendance = await _askAttendance();
    if (attendance == null) return;

    setState(() => _uploading = true);
    try {
      final userProv = context.read<UserProvider>();
      final int userId = userProv.userId ?? 1; // ensure non-null int (fallback 1)

      final token = userProv.profileData?['token'] as String?; // if you store token

      final api = ApiClient();
      if (token != null && token.isNotEmpty) {
        api.setAuthToken(token);
      }

      final result = await api.uploadImage(
        imageFile: _image!,
        attendance: attendance,
        userId: userId, // now guaranteed int
      );

      if (result is ApiOk) {
        setState(() => _image = null);
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image uploaded successfully')),
        );

        // Navigate to History; it will auto-load recent images for this user.
        Navigator.pushNamed(context, R.history);
      } else if (result is ApiErr) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unexpected response')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload error: $e')),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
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
                              onPressed: _uploading ? () {} : () => setState(() => _image = null),
                              text: _uploading ? 'Please wait...' : 'Cancel',
                            ),
                            const SizedBox(width: 16),
                            GlassyButton(onPressed: _uploading ? () {} : _uploadImage, text: _uploading ? 'Uploading...' : 'Upload'),
                          ],
                        ),
                        const SizedBox(height: 20),
                        GlassyButton(onPressed: _uploading ? () {} : _pickImage, text: isIOS ? 'Pick Another Photo' : 'Pick Another Image'),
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
