import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:http/http.dart' as http;
import 'dart:convert';

// --- Cloudinary Upload Function (Kept as is) ---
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

class EditRelicScreen extends StatefulWidget {
  final String docId;
  final String name;
  final String description;
  final List<String> imageUrls; // Original list of all image URLs

  const EditRelicScreen({
    super.key,
    required this.docId,
    required this.name,
    required this.description,
    required this.imageUrls,
  });

  @override
  State<EditRelicScreen> createState() => _EditRelicScreenState();
}

class _EditRelicScreenState extends State<EditRelicScreen> {
  late TextEditingController _nameController;
  late TextEditingController _descController;
  final ImagePicker _picker = ImagePicker();

  // State for all images
  List<String> _currentImageUrls = []; // Existing and uploaded (network)
  List<File> _newGalleryFiles = [];    // Newly picked files (local)

  // Special state for thumbnail, which is the first image in the list
  File? _newThumbnailFile; // A newly picked image for the thumbnail slot (index 0)

  // Maximum allowed images
  static const int MAX_IMAGES = 5;

  bool _isChanged = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.name);
    _descController = TextEditingController(text: widget.description);
    _currentImageUrls = List.from(widget.imageUrls); // Initialize with original URLs

    _nameController.addListener(() => _setChanged(true));
    _descController.addListener(() => _setChanged(true));
  }

  @override
  void dispose() {
    _nameController.removeListener(() => _setChanged(true));
    _descController.removeListener(() => _setChanged(true));
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _setChanged(bool changed) {
    if (_isChanged != changed) {
      setState(() {
        _isChanged = changed;
      });
    }
  }

  String _sanitizeRelicName(String name) {
    return name.toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');
  }

  // Function to show image source dialog (Camera/Gallery) for Thumbnail
  void _showThumbnailSourceDialog() {
    // Check for max image limit only if the thumbnail slot is currently empty,
    // as replacing the thumbnail doesn't increase the total count.
    if (_currentImageUrls.isEmpty && _newThumbnailFile == null && _newGalleryFiles.length >= MAX_IMAGES) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot add more than 5 images (including the thumbnail).')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Change Thumbnail Source',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.brown),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.brown),
                title: const Text('Take a Picture'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickThumbnail(ImageSource.camera);
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.brown),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.of(context).pop();
                  _pickThumbnail(ImageSource.gallery);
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

  Future<void> _pickThumbnail(ImageSource source) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      // Update state to show local preview immediately
      setState(() {
        _newThumbnailFile = File(pickedFile.path);
        _setChanged(true);
      });
    }
  }

  // Check limit before picking
  Future<void> _pickGalleryImage(ImageSource source, Function(VoidCallback) setDialogState) async {
    final currentCount = _getFullImageList().length;
    if (currentCount >= MAX_IMAGES) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot add more than 5 images (including the thumbnail).')),
      );
      return;
    }

    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setDialogState(() { // Use dialog state setter
        _newGalleryFiles.add(File(pickedFile.path));
        _setChanged(true);
      });
    }
  }

  // Dialog to choose source for new gallery image
  void _showAddImageSourceDialog(Function(VoidCallback) setDialogState) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Add Image Source',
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
                  await _pickGalleryImage(ImageSource.camera, setDialogState);
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.brown),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await _pickGalleryImage(ImageSource.gallery, setDialogState);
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

  Future<String?> _uploadNewThumbnail(File imageFile) async {
    return await _uploadImageToCloudinary(imageFile);
  }

  // --- Gallery Management Functions ---

  // Gets the full list of images (network + local files) for display
  List<dynamic> _getFullImageList() {
    final List<dynamic> fullList = [];

    // 1. Thumbnail (if new local file exists)
    if (_newThumbnailFile != null) {
      fullList.add({'type': 'file', 'data': _newThumbnailFile!, 'isThumbnail': true});
    }
    // 2. Existing Thumbnail (from network)
    else if (_currentImageUrls.isNotEmpty) {
      fullList.add({'type': 'network', 'data': _currentImageUrls.first, 'isThumbnail': true});
    }

    // 3. Remaining existing network images
    if (_currentImageUrls.length > 1) {
      for (var i = 1; i < _currentImageUrls.length; i++) {
        fullList.add({'type': 'network', 'data': _currentImageUrls[i], 'isThumbnail': false});
      }
    }

    // 4. New gallery images (local files)
    for (var file in _newGalleryFiles) {
      fullList.add({'type': 'file', 'data': file, 'isThumbnail': false});
    }

    return fullList;
  }

  // Removes an image based on its index in the full list
  void _removeImageAtIndex(int index) {
    setState(() {
      final fullList = _getFullImageList();
      // Ensure the index is valid before trying to access it
      if (index >= fullList.length) return;

      final item = fullList[index];

      if (item['isThumbnail']) {
        // Removing the thumbnail
        if (item['type'] == 'file') {
          _newThumbnailFile = null;
        } else {
          // If the thumbnail is network, remove it from the URL list
          if (_currentImageUrls.isNotEmpty) {
            _currentImageUrls.removeAt(0);
          }
        }
      } else {
        // Removing a regular gallery image
        if (item['type'] == 'file') {
          _newGalleryFiles.remove(item['data']);
        } else {
          _currentImageUrls.remove(item['data']);
        }
      }
      _setChanged(true);
    });
  }

  Future<void> _removeAllImages(Function(VoidCallback) setDialogState) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Remove All Images'),
        content: const Text('Are you sure you want to remove ALL images? This includes the thumbnail and all gallery images.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Yes, Remove All'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setDialogState(() { // Update state in the dialog
        _newThumbnailFile = null;
        _currentImageUrls.clear();
        _newGalleryFiles.clear();
        _setChanged(true);
      });
      if (mounted) Navigator.pop(context); // Close the confirmation dialog
    }
  }

  void _showGalleryManagementDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final fullList = _getFullImageList();

            // Calculate height needed for the grid:
            // 5 images max, 2 per row. Max 3 rows (2 full + 1 empty/partial).
            // Image card height is about 100-120. Let's use a fixed max height that accommodates 2 rows of images + padding.
            const double GRID_ITEM_HEIGHT = 120.0;
            const double GRID_SPACING = 10.0;

            // Calculated height for 2 rows + padding + actions row
            double contentHeight = (fullList.isEmpty ? 60.0 : ((fullList.length / 2).ceil() * GRID_ITEM_HEIGHT) + ((fullList.length / 2).ceil() - 1) * GRID_SPACING + 20.0);

            // Minimum height for "No images" message
            contentHeight = contentHeight < 60 ? 60 : contentHeight;

            // Add height for the action buttons row and its padding
            const double ACTION_ROW_HEIGHT = 60.0;
            double finalContentHeight = contentHeight + ACTION_ROW_HEIGHT;

            return AlertDialog(
              title: const Text('Manage Gallery Images'),
              content: SizedBox(
                // Set width constraint for stability
                width: MediaQuery.of(context).size.width * 0.8,
                // Set height constraint based on calculated content, capped by a max value
                height: finalContentHeight > MediaQuery.of(context).size.height * 0.6
                    ? MediaQuery.of(context).size.height * 0.6
                    : finalContentHeight,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Grid View for Images
                    if (fullList.isNotEmpty)
                    // Use Flexible to take up space required by content or max available space
                      Flexible(
                        child: GridView.builder(
                          // Use shrinkWrap: true here to allow the GridView to determine its height based on its content,
                          // but the outer SizedBox provides the overall height constraint for the Column.
                          shrinkWrap: true,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: GRID_SPACING,
                            mainAxisSpacing: GRID_SPACING,
                            childAspectRatio: 1.0, // Ensure square items
                          ),
                          itemCount: fullList.length,
                          itemBuilder: (context, index) {
                            final item = fullList[index];
                            final isThumbnail = item['isThumbnail'] as bool;
                            return Stack(
                              alignment: Alignment.topRight,
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    border: Border.all(color: isThumbnail ? Colors.brown : Colors.grey),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: item['type'] == 'file'
                                        ? Image.file(item['data'] as File, fit: BoxFit.cover, width: double.infinity, height: double.infinity)
                                        : Image.network(item['data'] as String, fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                                  ),
                                ),
                                if (isThumbnail)
                                  Positioned(
                                    top: 4,
                                    left: 4,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.brown,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text('Thumbnail', style: TextStyle(color: Colors.white, fontSize: 10)),
                                    ),
                                  ),
                                // IconButton to remove image
                                IconButton(
                                  icon: const Icon(Icons.cancel, color: Colors.red),
                                  onPressed: () {
                                    setDialogState(() {
                                      _removeImageAtIndex(index);
                                    });
                                  },
                                ),
                              ],
                            );
                          },
                        ),
                      )
                    else
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20.0),
                        child: Text('No images added yet. Tap "Add Image" to start.'),
                      ),

                    const SizedBox(height: 20),

                    // Actions Row - Overflow fix is robust using Expanded/FittedBox
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 0.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              // Disable if limit reached and the list isn't empty (we can still add if the list is empty and we replace the thumbnail)
                              onPressed: fullList.length < MAX_IMAGES
                                  ? () => _showAddImageSourceDialog(setDialogState)
                                  : null,
                              icon: const Icon(Icons.add_a_photo, size: 18),
                              label: const FittedBox(child: Text('Add Image', style: TextStyle(fontSize: 12))),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.brown.shade100,
                                foregroundColor: Colors.brown,
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                                disabledBackgroundColor: Colors.grey[300], // Visual cue when disabled
                              ),
                            ),
                          ),
                          if (fullList.isNotEmpty) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _removeAllImages(setDialogState),
                                icon: const Icon(Icons.delete_forever, size: 18),
                                label: const FittedBox(child: Text('Remove All', style: TextStyle(fontSize: 12))),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Display image count and limit
                    if (fullList.length < MAX_IMAGES)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          '${fullList.length} / $MAX_IMAGES images',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                        ),
                      ),
                    if (fullList.length >= MAX_IMAGES)
                      const Padding(
                        padding: EdgeInsets.only(top: 8.0),
                        child: Text(
                          'Maximum limit of 5 images reached.',
                          style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- Save Changes Logic (Kept as is) ---
  Future<void> _saveChanges() async {
    final relicName = _nameController.text.trim();
    if (relicName.isEmpty || _descController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name and description cannot be empty.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save Changes?'),
        content: const Text('Are you sure you want to save the changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.brown),
            child: const Text('Yes'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator(color: Colors.brown)),
      );

      try {
        List<String> finalImageUrls = List.from(_currentImageUrls);

        // 1. Handle Thumbnail Change (If a new local file was picked for the thumbnail slot)
        if (_newThumbnailFile != null) {
          final thumbnailUrl = await _uploadNewThumbnail(_newThumbnailFile!);

          if (thumbnailUrl == null) {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Failed to upload new thumbnail. Aborting save.')),
            );
            return;
          }

          // Replace the first URL (thumbnail) or add it if the list was empty
          if (finalImageUrls.isNotEmpty) {
            finalImageUrls[0] = thumbnailUrl;
          } else {
            finalImageUrls.add(thumbnailUrl);
          }
        }

        // 2. Upload New Gallery Images (If any were picked)
        if (_newGalleryFiles.isNotEmpty) {
          for (var i = 0; i < _newGalleryFiles.length; i++) {
            final file = _newGalleryFiles[i];
            final galleryUrl = await _uploadImageToCloudinary(file);

            if (galleryUrl != null) {
              finalImageUrls.add(galleryUrl);
            } else {
              // Log failure but continue with other uploads/save
              print('Failed to upload gallery image ${file.path}.');
            }
          }
        }

        // Final check for image limit (shouldn't happen with the new logic, but good for safety)
        if (finalImageUrls.length > MAX_IMAGES) {
          finalImageUrls = finalImageUrls.sublist(0, MAX_IMAGES);
        }

        // 3. Finalize image list: The list `finalImageUrls` now contains
        //    - The new uploaded thumbnail (if changed),
        //    - Remaining original images (if not removed), and
        //    - Newly uploaded gallery images.

        // 4. Update Firestore document (using the correct 'images' field)
        await FirebaseFirestore.instance.collection('relics').doc(widget.docId).update({
          'name': relicName,
          'description': _descController.text.trim(),
          'images': finalImageUrls, // Update with the consolidated list
          'updatedAt': FieldValue.serverTimestamp(),
        });

        Navigator.of(context).pop();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Relic updated successfully!')),
        );

        Navigator.pop(context);
      } catch (e) {
        Navigator.of(context).pop();
        print('Error updating relic: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update relic. Please try again.')),
        );
      }
    }
  }

  // --- Cancel Confirmation (Kept as is) ---
  Future<bool> _confirmCancel() async {
    // Check if name, description, thumbnail, or image lists have changed
    final nameChanged = _nameController.text.trim() != widget.name.trim();
    final descChanged = _descController.text.trim() != widget.description.trim();
    // Simplified change check for images: new local files, or list lengths don't match, or first image URL changed.
    final imagesChanged = _newThumbnailFile != null || _newGalleryFiles.isNotEmpty || _currentImageUrls.length != widget.imageUrls.length || (_currentImageUrls.isNotEmpty && widget.imageUrls.isNotEmpty && _currentImageUrls.first != widget.imageUrls.first);


    if (!nameChanged && !descChanged && !imagesChanged) return true;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard Changes?'),
        content: const Text('Do you want to exit without saving the changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: Colors.brown),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Yes'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    // Logic to determine the thumbnail image source for the main screen
    ImageProvider? thumbnailImageProvider;
    if (_newThumbnailFile != null) {
      thumbnailImageProvider = FileImage(_newThumbnailFile!);
    } else if (_currentImageUrls.isNotEmpty) {
      thumbnailImageProvider = NetworkImage(_currentImageUrls.first);
    }

    return WillPopScope(
      onWillPop: _confirmCancel,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Edit Relic'),
          backgroundColor: Colors.brown,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 2,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                'Relic Thumbnail',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Center(
                child: GestureDetector(
                  onTap: _showThumbnailSourceDialog, // Use the existing function for thumbnail
                  child: Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.brown),
                      image: thumbnailImageProvider != null
                          ? DecorationImage(
                        image: thumbnailImageProvider,
                        fit: BoxFit.cover,
                      )
                          : null,
                    ),
                    child: (thumbnailImageProvider == null)
                        ? const Icon(Icons.add_a_photo, size: 40, color: Colors.brown)
                        : null,
                  ),
                ),
              ),

              // --- Gallery Management Button ---
              const SizedBox(height: 15),
              ElevatedButton.icon(
                onPressed: _showGalleryManagementDialog,
                icon: const Icon(Icons.photo_library),
                label: const Text('Manage Gallery Images'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.brown.shade100,
                  foregroundColor: Colors.brown,
                ),
              ),
              // -------------------------------------

              const SizedBox(height: 30),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Relic Name',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.brown.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Description',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _descController,
                maxLines: 4,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.brown.shade50,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () async {
                      bool shouldPop = await _confirmCancel();
                      if (shouldPop) {
                        Navigator.pop(context);
                      }
                    },
                    icon: const Icon(Icons.cancel),
                    label: const Text('Cancel'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.brown[300],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _isChanged ? _saveChanges : null,
                    icon: const Icon(Icons.save),
                    label: const Text('Save'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.brown,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}