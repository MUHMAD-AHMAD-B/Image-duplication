// lib/screens/camera_page.dart
// ignore_for_file: use_build_context_synchronously

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';

import 'package:provider/provider.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';
import 'package:image_duplication_mobile_ui/api/api_client.dart';
import 'package:image_duplication_mobile_ui/api/api_result.dart';
import 'package:image_duplication_mobile_ui/state_management/user_provider.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  CameraController? _controller;
  late Future<void> _initializeControllerFuture;

  List<CameraDescription> _cameras = <CameraDescription>[];
  int _currentIndex = 0;
  String? _imagePath;

  bool _isUploading = false;
  int _lastAttendance = 1;

  @override
  void initState() {
    super.initState();
    _initAll();
  }

  Future<void> _initAll() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('No cameras available.')));
        return;
      }
      final backIdx = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      _currentIndex = backIdx >= 0 ? backIdx : 0;
      await _startController(_currentIndex);
      if (mounted) setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Camera init failed: $e')));
    }
  }

  Future<void> _startController(int index) async {
    await _controller?.dispose();
    final cam = _cameras[index];
    _controller = CameraController(
      cam,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    _initializeControllerFuture = _controller!.initialize();
  }

  Future<void> _switchCamera() async {
    if (_cameras.length <= 1) return;
    final isFront = _cameras[_currentIndex].lensDirection == CameraLensDirection.front;
    int next = _currentIndex;
    if (isFront) {
      final backIdx = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      next = backIdx >= 0 ? backIdx : (_currentIndex + 1) % _cameras.length;
    } else {
      final frontIdx = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.front);
      next = frontIdx >= 0 ? frontIdx : (_currentIndex + 1) % _cameras.length;
    }
    _currentIndex = next;
    await _startController(_currentIndex);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<String> _savePictureToAppDocs(XFile picture) async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, '${DateTime.now().millisecondsSinceEpoch}.jpg');
    final file = File(path);
    await file.writeAsBytes(await picture.readAsBytes());
    return path;
  }

  Future<void> _takePicture() async {
    try {
      await _initializeControllerFuture;
      if (!mounted || _controller == null) return;
      if (_controller!.value.isTakingPicture) return;
      final XFile shot = await _controller!.takePicture();
      final savedPath = await _savePictureToAppDocs(shot);
      setState(() => _imagePath = savedPath);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error capturing: $e')));
    }
  }

  Future<void> _saveToGallery() async {
    if (_imagePath == null) return;
    try {
      final file = File(_imagePath!);
      if (!await file.exists()) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('File not found.')));
        return;
      }
      final Uint8List bytes = await file.readAsBytes();
      final name = 'IMG_${DateTime.now().millisecondsSinceEpoch}';
      final result = await ImageGallerySaverPlus.saveImage(bytes,
          quality: 100, name: name, isReturnImagePathOfIOS: true);

      final success = (result['isSuccess'] == true) || (result['is_success'] == true);
      final savedPath = result['filePath'] ?? result['file_path'];
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(success
              ? (savedPath != null ? 'Saved: $savedPath' : 'Saved to Gallery.')
              : 'Save failed.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gallery save failed: $e')));
    }
  }

  Future<int?> _promptAttendance() async {
    final controller = TextEditingController(text: _lastAttendance.toString());
    String? errorText;

    final value = await showDialog<int?>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            title: const Text('Enter Attendance'),
            content: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(hintText: 'e.g., 1', errorText: errorText),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(null), child: const Text('Cancel')),
              ElevatedButton(
                  onPressed: () {
                    final txt = controller.text.trim();
                    final parsed = int.tryParse(txt);
                    if (parsed == null || parsed < 0) {
                      setState(() => errorText = 'Enter a valid non-negative number');
                      return;
                    }
                    Navigator.of(ctx).pop(parsed);
                  },
                  child: const Text('OK'))
            ],
          );
        },
      ),
    );

    if (value != null) _lastAttendance = value;
    return value;
  }

  Future<void> _uploadPhoto() async {
    if (_imagePath == null) return;
    final attendance = await _promptAttendance();
    if (attendance == null) return;

    setState(() => _isUploading = true);
    try {
      final file = File(_imagePath!);
      if (!await file.exists()) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('File not found.')));
        return;
      }
      final api = ApiClient();
      final res = await api.uploadImage(
          imageFile: file, attendance: attendance, userId: _currentUserId(context));

      if (res is ApiOk) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Uploaded successfully.')));
        Navigator.of(context).pushNamed(R.history, arguments: {'refresh': true});
      } else if (res is ApiErr) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload failed: ${res.message}')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload error: $e')));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  int _currentUserId(BuildContext context) {
    final id = context.read<UserProvider>().userId;
    return (id is int && id > 0) ? id : 1;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Camera Page'),
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Switch camera',
            onPressed: _cameras.length <= 1 ? null : _switchCamera,
            icon: const Icon(Icons.cameraswitch_rounded, color: Colors.white),
          ),
        ],
      ),
      body: Center(
        child: _imagePath == null
            ? (controller == null
                ? const CircularProgressIndicator()
                : FutureBuilder(
                    future: _initializeControllerFuture,
                    builder: (ctx, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const CircularProgressIndicator();
                      }
                      if (snap.hasError) return Text('Camera error: ${snap.error}');
                      return Stack(children: [
                        Positioned.fill(child: CameraPreview(controller)),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 24,
                          child: ElevatedButton(
                            onPressed: _takePicture,
                            style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                shape: const StadiumBorder()),
                            child: const Text('Take Picture'),
                          ),
                        )
                      ]);
                    }))
            : _buildPreview(context),
      ),
    );
  }

  Widget _buildPreview(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(File(_imagePath!), fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton(
                  onPressed: () => setState(() => _imagePath = null),
                  child: const Text('Retake Photo')),
              ElevatedButton(
                  onPressed: () => Navigator.of(context).pushNamed(R.home),
                  child: const Text('Back to Home')),
              ElevatedButton(onPressed: _saveToGallery, child: const Text('Save to Gallery')),
              ElevatedButton(
                  onPressed: _isUploading ? null : _uploadPhoto,
                  child: _isUploading
                      ? const SizedBox(
                          width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Upload Photo')),
            ],
          ),
        ],
      ),
    );
  }
}
