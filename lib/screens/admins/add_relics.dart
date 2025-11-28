import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:http/http.dart' as http;
import 'dart:convert';

class AddRelicsScreen extends StatefulWidget {
  const AddRelicsScreen({super.key});

  @override
  _AddRelicsScreenState createState() => _AddRelicsScreenState();
}

class _AddRelicsScreenState extends State<AddRelicsScreen> {
  final List<File?> _relicImages = [];
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // --- CLOUDINARY UPLOAD FUNCTION ---
  Future<String?> _uploadImageToCloudinary(File imageFile) async {
    const String CLOUD_NAME = 'dz7jkngzf';
    const String UPLOAD_PRESET = 'matamuseo_relics_upload';

    final uri = Uri.parse('https://api.cloudinary.com/v1_1/$CLOUD_NAME/image/upload');

    try {
      var request = http.MultipartRequest('POST', uri)
        ..fields['upload_preset'] = UPLOAD_PRESET;

      // Create the MultipartFile from the local image path
      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          imageFile.path,
        ),
      );

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['secure_url'] as String;
      } else {
        print('Cloudinary Upload Failed with status ${response.statusCode}: ${response.body}');
        print('Response Body: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Error uploading image to Cloudinary: $e');
      return null;
    }
  }

  void _showImagePicker(int index) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Select Image Source',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.brown),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.brown),
                title: const Text('Take a Picture'),
                onTap: () async {
                  Navigator.of(context).pop();
                  final pickedFile = await _picker.pickImage(source: ImageSource.camera);
                  if (pickedFile != null) {
                    setState(() {
                      if (index < _relicImages.length) {
                        _relicImages[index] = File(pickedFile.path);
                      } else {
                        _relicImages.add(File(pickedFile.path));
                      }
                    });
                  }
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.brown),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.of(context).pop();
                  final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
                  if (pickedFile != null) {
                    setState(() {
                      if (index < _relicImages.length) {
                        _relicImages[index] = File(pickedFile.path);
                      } else {
                        _relicImages.add(File(pickedFile.path));
                      }
                    });
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildImagePreview(int index) {
    final isImagePresent = _relicImages.length > index && _relicImages[index] != null;
    final isAddable = index <= _relicImages.length && index < 5;

    return GestureDetector(
      onTap: isAddable ? () => _showImagePicker(index) : null,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 5),
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: isAddable ? Colors.brown[100] : Colors.grey[200],
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.brown.shade300),
        ),
        child: isImagePresent
            ? ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(_relicImages[index]!, fit: BoxFit.cover),
        )
            : Center(
          child: Icon(
              isAddable ? Icons.add_a_photo : Icons.lock,
              size: 40,
              color: isAddable ? Colors.brown : Colors.grey[400]
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSaveRelic() async {
    if (_nameController.text.trim().isEmpty || _descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name and description are required')),
      );
      return;
    }

    if (_relicImages.isEmpty || _relicImages.first == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one image for the relic thumbnail.')),
      );
      return;
    }

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save Relic?'),
        content: const Text('Are you sure you want to save this relic?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.brown[600],
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (shouldSave == true) {
      _saveRelic();
    }
  }

  String _sanitizeRelicName(String name) {
    return name.toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');
  }

  void _saveRelic() async {
    final relicName = _nameController.text.trim();
    final sanitizedName = _sanitizeRelicName(relicName);

    if (sanitizedName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a valid relic name.')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.brown)),
    );

    try {
      List<String> imageUrls = [];

      // --- UPLOAD USING CLOUDINARY ---
      for (int i = 0; i < _relicImages.length; i++) {
        File? imageFile = _relicImages[i];
        if (imageFile != null) {
          // 1. Upload to Cloudinary
          final downloadUrl = await _uploadImageToCloudinary(imageFile);

          if (downloadUrl != null) {
            imageUrls.add(downloadUrl);
          } else {
            print('Skipping image $i due to Cloudinary upload failure.');
          }
        }
      }

      // Save to Firestore using the correct field name 'images'
      await FirebaseFirestore.instance.collection('relics').add({
        'name': relicName,
        'description': _descriptionController.text.trim(),
        'images': imageUrls,
        'createdAt': FieldValue.serverTimestamp(),
      });
      // ----------------------------------------

      Navigator.of(context).pop();

      // Show success message and clear form
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Relic saved successfully!')),
      );

      // Clear the form fields and image previews
      setState(() {
        _nameController.clear();
        _descriptionController.clear();
        _relicImages.clear();
      });

      // Exit the Add Relics screen after successful save.
      Navigator.pop(context);

    } catch (e) {
      Navigator.of(context).pop();
      print('Error saving relic: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save relic. Please try again.')),
      );
    }
  }

  Future<bool> _confirmExit() async {
    return await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Exit without saving?'),
          content: const Text('Are you sure you want to go back? The relic will not be saved.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Stay'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.brown[600],
                foregroundColor: Colors.white,
              ),
              child: const Text('Exit'),
            ),
          ],
        );
      },
    ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _confirmExit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Add New Relics'),
          backgroundColor: Colors.brown[500],
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              if (await _confirmExit()) {
                Navigator.pop(context);
              }
            },
          ),
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.brown.shade50, Colors.brown.shade100],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: ListView(
              children: [
                const SizedBox(height: 30),
                const Text(
                  'Upload images (up to 5 images)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.brown.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.brown.shade300),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.brown.shade200.withOpacity(0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(
                        _relicImages.length + 1 > 5 ? 5 : _relicImages.length + 1,
                            (index) => _buildImagePreview(index),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.brown.shade200.withOpacity(0.4),
                        blurRadius: 10,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Relic Name',
                          prefixIcon: Icon(Icons.title),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 30),
                      TextField(
                        controller: _descriptionController,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Relic Description',
                          prefixIcon: Icon(Icons.description),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 35),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.brown[600],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: _confirmSaveRelic,
                          icon: const Icon(Icons.save),
                          label: const Text(
                            'Save Relic',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}