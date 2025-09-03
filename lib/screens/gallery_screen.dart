import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:ui'; // For BackdropFilter for glassy effect

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  _GalleryScreenState createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  File? _image; // Variable to store selected image
  final ImagePicker _picker = ImagePicker(); // For picking images

  // List to store albums
  List<AssetPathEntity> _albums = [];

  @override
  void initState() {
    super.initState();
    _requestPermission(); // Request permission on screen load
  }

  // Request permission for photo access
  Future<void> _requestPermission() async {
    final permissionStatus = await Permission.photos.request();

    // Log the permission status for debugging
    print("Permission Status: ${permissionStatus.isGranted ? "Granted" : "Denied"}");

    if (permissionStatus.isGranted) {
      // Permission granted, load albums and pick an image
      print("Permission granted");
      _loadAlbums();
    } else if (permissionStatus.isDenied) {
      // If permission is denied, show a dialog asking to go to settings
      print("Permission denied");
      _showPermissionDeniedDialog();
    } else if (permissionStatus.isPermanentlyDenied) {
      // If permission is permanently denied, guide the user to the settings page
      print("Permission permanently denied");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permission permanently denied. Please enable it from settings.')),
      );
      openAppSettings(); // Opens app settings to enable permissions manually
    }
  }

  // Load albums from the gallery
  Future<void> _loadAlbums() async {
    final albums = await PhotoManager.getAssetPathList(onlyAll: true);

    setState(() {
      _albums = albums; // Store albums
    });
  }

  // Pick image from gallery using ImagePicker
  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path); // Store the selected image
      });
    }
  }

  // Function to display the selected photo from an album
  Future<void> _showAlbumPhotos(AssetPathEntity album) async {
    final assets = await album.getAssetListRange(start: 0, end: 100); // Get first 100 images

    // Display the images from the album
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        content: GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3),
          itemCount: assets.length,
          itemBuilder: (context, index) {
            return GestureDetector(
              onTap: () async {
                final asset = assets[index];
                final file = await asset.file; // Await to get the actual file

                // Check if file is not null
                if (file != null) {
                  setState(() {
                    _image = file; // Set the selected image
                  });
                  Navigator.pop(context); // Close the album view
                } else {
                  print("No file found");
                }
              },
              child: FutureBuilder<File?>(  // Await the future to get the file
                future: assets[index].file,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.done) {
                    if (snapshot.hasData) {
                      return Image.file(
                        snapshot.data!,  // Use the file after it's resolved
                        fit: BoxFit.cover,
                      );
                    } else {
                      return const Icon(Icons.error, color: Colors.white); // In case of error
                    }
                  } else {
                    return const CircularProgressIndicator();  // While loading
                  }
                },
              ),
            );
          },
        ),
      ),
    );
  }

  // Upload the selected image (You can implement this later)
  void _uploadImage() {
    if (_image != null) {
      // Upload logic will go here (to be implemented later)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uploading the image...')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No image selected')),
      );
    }
  }

  // Show a dialog when permission is denied
  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // Prevent dismissing the dialog by tapping outside
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Permission Denied'),
          content: const Text('You have denied the permission to access photos. Would you like to go to settings and enable it?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              child: const Text('Deny'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
                openAppSettings(); // Opens app settings for permission management
              },
              child: const Text('Go to Settings'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gallery', style: TextStyle(fontFamily: 'RAKAS', color: Color.fromARGB(255, 233, 228, 228))), // Using Rakkas font
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          color: Colors.white,
          onPressed: () => Navigator.of(context).pop(),
        ),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [const Color.fromARGB(255, 99, 117, 100), const Color.fromARGB(255, 6, 101, 11)], // Green and Dark Green
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Gallery Above AppBar: White Background
          Column(
            children: [
              // Display albums
              if (_albums.isNotEmpty)
                ListView.builder(
                  shrinkWrap: true,
                  itemCount: _albums.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      title: Text(
                        _albums[index].name,
                        style: const TextStyle(color: Colors.black, fontFamily: 'RAKAS'),
                      ),
                      onTap: () => _showAlbumPhotos(_albums[index]),
                    );
                  },
                ),
            ],
          ),
          // Display selected image or image pick button
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [const Color.fromARGB(0, 4, 87, 7), const Color.fromARGB(255, 2, 40, 5)], // Gradient of green shades
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: _image == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'No image selected',
                            style: TextStyle(color: Colors.white, fontSize: 18),
                          ),
                          const SizedBox(height: 20),
                          // Add button to pick an image if permission is granted
                          GlassyButton(
                            onPressed: _pickImage,
                            text: 'Pick Image from Gallery',
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Display selected image
                          Image.file(
                            _image!,
                            height: 300,
                            width: 300,
                            fit: BoxFit.cover,
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Cancel button to reset the selected image
                              GlassyButton(
                                onPressed: () {
                                  setState(() {
                                    _image = null; // Reset the selected image
                                  });
                                },
                                text: 'Cancel',
                              ),
                              const SizedBox(width: 20),
                              // Upload button to simulate upload
                              GlassyButton(
                                onPressed: _uploadImage,
                                text: 'Upload',
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Glassy Button Widget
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
            backgroundColor: Colors.transparent, // Transparent background
            side: BorderSide(color: Colors.white, width: 2), // White border
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
          ),
          child: Text(
            text,
            style: const TextStyle(color: Colors.white, fontFamily: 'RAKAS'),
          ),
        ),
      ),
    );
  }
}
