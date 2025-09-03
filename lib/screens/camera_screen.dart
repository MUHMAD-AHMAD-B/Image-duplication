import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  CameraController? _controller;
  late Future<void> _initializeControllerFuture;

  List<CameraDescription> _cameras = <CameraDescription>[];
  int _currentIndex = 0; // active camera index
  String? _imagePath;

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
        ScaffoldMessenger.of(context as BuildContext).showSnackBar(
          const SnackBar(content: Text('No cameras available on this device.')),
        );
        return;
      }
      // Prefer back camera if present
      final backIdx = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      _currentIndex = backIdx >= 0 ? backIdx : 0;
      await _startController(_currentIndex);
      if (mounted) setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context as BuildContext).showSnackBar(
        SnackBar(content: Text('Camera init failed: $e')),
      );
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
    // Toggle between front/back when possible, else rotate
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

  // Save to app documents directory
  Future<String> _savePicture(XFile picture) async {
    final dir = await getApplicationDocumentsDirectory();
    final path = join(dir.path, '${DateTime.now().millisecondsSinceEpoch}.jpg');
    final file = File(path);
    await file.writeAsBytes(await picture.readAsBytes());
    return path;
  }

  Future<void> _takePicture() async {
    try {
      await _initializeControllerFuture;
      if (!mounted || _controller == null) return;

      // avoid double capture
      if (_controller!.value.isTakingPicture) return;

      final XFile shot = await _controller!.takePicture();
      final savedPath = await _savePicture(shot);

      setState(() {
        _imagePath = savedPath;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context as BuildContext).showSnackBar(
        SnackBar(content: Text('Error capturing the picture: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Camera Page'),
        backgroundColor: Colors.black,
        titleTextStyle: const TextStyle(color: Colors.white),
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
                : FutureBuilder<void>(
                    future: _initializeControllerFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const CircularProgressIndicator();
                      }
                      if (snapshot.hasError) {
                        return Text('Camera error: ${snapshot.error}');
                      }
                      return Stack(
                        children: [
                          Positioned.fill(child: CameraPreview(controller)),
                          Positioned(
                            left: 16,
                            right: 16,
                            bottom: 24,
                            child: ElevatedButton(
                              onPressed: _takePicture,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                shape: const StadiumBorder(),
                              ),
                              child: const Text('Take Picture'),
                            ),
                          ),
                        ],
                      );
                    },
                  ))
            : _buildPreview(context),
      ),
    );
  }

  // Preview with wrapped buttons (no overflow)
  Widget _buildPreview(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(_imagePath!),
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              ElevatedButton(
                onPressed: () => setState(() => _imagePath = null),
                child: const Text('Retake Photo'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushNamed(R.home),
                child: const Text('Back to Home'),
              ),
              ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Upload functionality will be added later')),
                  );
                },
                child: const Text('Upload Photo'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
