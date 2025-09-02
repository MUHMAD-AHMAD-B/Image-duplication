import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_duplication_mobile_ui/utils/routes.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  _CameraPageState createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;

  // List of available cameras
  List<CameraDescription>? cameras;

  // Store the picture path temporarily
  String? _imagePath;

  @override
  void initState() {
    super.initState();
    // Initialize the camera
    _initializeCamera();
  }

  // Initialize the camera
  Future<void> _initializeCamera() async {
    // Retrieve the list of available cameras
    cameras = await availableCameras();

    // Initialize the camera controller with the first camera
    _controller = CameraController(cameras![0], ResolutionPreset.high);
    _initializeControllerFuture = _controller.initialize();

    // Update the UI after the controller has been initialized
    setState(() {});
  }

  @override
  void dispose() {
    // Dispose of the controller when the widget is disposed
    _controller.dispose();
    super.dispose();
  }

  // Save the picture to the local file system
  Future<String> _savePicture(XFile picture) async {
    final directory = await getApplicationDocumentsDirectory();
    final String imagePath = join(directory.path, '${DateTime.now().millisecondsSinceEpoch}.jpg');
    final File file = File(imagePath);

    // Copy the image to the new location
    await file.writeAsBytes(await picture.readAsBytes());
    return imagePath;
  }

  // Take a picture
  Future<void> _takePicture() async {
    try {
      // Ensure the camera is initialized
      await _initializeControllerFuture;

      // Take a picture and get the file
      final XFile picture = await _controller.takePicture();

      // Save the picture locally
      String imagePath = await _savePicture(picture);

      setState(() {
        _imagePath = imagePath; // Store the image path for preview
      });
    } catch (e) {
      print("Error while taking picture: $e");
      ScaffoldMessenger.of(context as BuildContext).showSnackBar(
        const SnackBar(content: Text('Error capturing the picture. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Camera Page'),
        backgroundColor: Colors.black,
        titleTextStyle: const TextStyle(color: Colors.white), // Set title text color to white
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white), // Set back button color to white
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: _imagePath == null
            ? FutureBuilder<void>(
                future: _initializeControllerFuture,
                builder: (context, snapshot) {
                  // If the controller is not initialized, show a loading spinner
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const CircularProgressIndicator();
                  } else if (snapshot.hasError) {
                    return Text('Error: ${snapshot.error}');
                  } else {
                    return Stack(
                      children: [
                        CameraPreview(_controller), // Display the camera preview
                        Positioned(
                          bottom: 20,
                          left: 50,
                          right: 50,
                          child: ElevatedButton(
                            onPressed: _takePicture, // Call the take picture method
                            child: const Text("Take Picture"),
                          ),
                        ),
                      ],
                    );
                  }
                },
              )
            : _buildPreview(), // If the image is taken, show the preview
      ),
    );
  }

  // Build the preview screen with options to retake, go home, or upload
  Widget _buildPreview() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.file(File(_imagePath!), fit: BoxFit.cover), // Display the taken picture
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Retake Button
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _imagePath = null; // Reset image path to null to retake
                });
              },
              child: const Text("Retake Photo"),
            ),
            const SizedBox(width: 20),
            // Back to Home Button
            ElevatedButton(
              onPressed: () {
              Navigator.of(context as BuildContext).pushNamed(R.duplicateAlert); // Go back to the previous screen
              },
              child: const Text("Back to Home"),
            ),
            const SizedBox(width: 20),
            // Upload Button (you can implement cloud upload later)
            ElevatedButton(
              onPressed: () {
                // Upload logic here (you can implement it later)
                ScaffoldMessenger.of(context as BuildContext).showSnackBar(
                  const SnackBar(content: Text('Upload functionality will be added later')),
                );
              },
              child: const Text("Upload Photo"),
            ),
          ],
        ),
      ],
    );
  }
}
