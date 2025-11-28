import 'dart:io';
import 'package:flutter/material.dart';
import 'package:matamuseo/services/auth.dart';
import 'package:image_picker/image_picker.dart';

class AddAdminProfileScreen extends StatefulWidget {
  final VoidCallback onAdminAdded; // Callback to notify when admin is added

  const AddAdminProfileScreen({super.key, required this.onAdminAdded});

  @override
  State<AddAdminProfileScreen> createState() => _AddAdminProfileScreenState();
}

class _AddAdminProfileScreenState extends State<AddAdminProfileScreen> {
  final AuthService _auth = AuthService();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool obscurePassword = true;
  File? _imageFile;
  String imageUrl = '';
  String selectedRole = 'admin';

  final ImagePicker _picker = ImagePicker();

  // START: Enhanced Password Validation Logic
  List<String> _validatePassword(String? val) {
    final List<String> errors = [];
    if (val == null || val.isEmpty) {
      errors.add('Password is required');
      return errors;
    }
    if (val.length < 8) {
      errors.add('At least 8 characters long');
    }
    if (!val.contains(RegExp(r'[A-Z]'))) {
      errors.add('At least one capital letter (A-Z)');
    }
    if (!val.contains(RegExp(r'[a-z]'))) {
      errors.add('At least one lowercase letter (a-z)');
    }
    if (!val.contains(RegExp(r'[0-9]'))) {
      errors.add('At least one number (0-9)');
    }
    if (!val.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]'))) {
      errors.add('At least one special character (!@#\$)');
    }
    return errors;
  }

  Widget _buildPasswordErrorWidget(List<String> errors) {
    if (errors.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning, color: Colors.red.shade600, size: 20),
              const SizedBox(width: 8),
              Text(
                'Password requires:',
                style: TextStyle(
                  color: Colors.red.shade700,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ...errors.map(
                (error) => Padding(
              padding: const EdgeInsets.only(left: 28.0, top: 2.0),
              child: Text(
                '• $error',
                style: TextStyle(
                  color: Colors.red.shade700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
  // END: Enhanced Password Validation Logic

  Future<void> _showImageSourceDialog() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Image Source'),
          content: const Text('Choose how you want to add a profile image'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                pickImage(ImageSource.camera);
              },
              child: const Text('Camera'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                pickImage(ImageSource.gallery);
              },
              child: const Text('Gallery'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  Future<void> pickImage(ImageSource source) async {
    final pickedImage = await _picker.pickImage(source: source);
    if (pickedImage != null) {
      setState(() {
        _imageFile = File(pickedImage.path);
      });
    }
  }

  Future<void> addAdminProfile() async {
    // Basic field validation
    if (usernameController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields')),
      );
      return;
    }

    // Password strength validation
    final passwordErrors = _validatePassword(passwordController.text.trim());
    if (passwordErrors.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password strength failed. Required: ${passwordErrors.join(', ')}'),
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    try {
      // Create admin using the new auth service
      print('Attempting to create admin: ${usernameController.text.trim()}');
      final success = await _auth.createAdmin(
        username: usernameController.text.trim(),
        password: passwordController.text.trim(),
        email: emailController.text.trim(),
        role: selectedRole,
        imageFile: _imageFile,
      );

      print('Admin creation result: $success');
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Admin profile added successfully!')),
        );

        // Notify the parent screen that an admin was added
        widget.onAdminAdded();

        // Clear the form
        usernameController.clear();
        emailController.clear();
        passwordController.clear();
        setState(() {
          _imageFile = null;
          imageUrl = '';
          selectedRole = 'admin';
        });

        // Exit the form
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to add admin. Username might already exist.')),
        );
      }
    } catch (e) {
      print('Error adding admin: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('An unexpected error occurred.')),
      );
    }
  }

  // MODIFIED: Conditional check for form data before showing dialog
  Future<bool> _onWillPop() async {
    // Check if any of the fields have content or if an image is selected
    final bool isFormDirty = usernameController.text.isNotEmpty ||
        emailController.text.isNotEmpty ||
        passwordController.text.isNotEmpty ||
        _imageFile != null;

    if (!isFormDirty) {
      return true; // Allow pop if the form is empty
    }

    // Show confirmation dialog if the form has data
    return await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Are you sure?'),
        // Enhanced message to clarify unsaved changes
        content: const Text('Do you want to exit without adding a profile? All unsaved changes will be lost.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes, Exit'), // Changed text for clarity
          ),
        ],
      ),
    ) ?? false;
  }

  @override
  void initState() {
    super.initState();
    // Add listener to password controller for real-time validation
    passwordController.addListener(() {
      setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final passwordErrors = _validatePassword(passwordController.text);

    return WillPopScope(
      onWillPop: _onWillPop, // Handles phone's back button/gesture
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Add Admin Profile'),
          backgroundColor: Colors.brown[500],
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              bool shouldPop = await _onWillPop(); // Handles AppBar back button
              if (shouldPop) {
                Navigator.of(context).pop();
              }
            },
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              const SizedBox(height: 20),
              // Profile Image Section
              Center(
                child: Column(
                  children: [
                    // Circular Profile Image Container
                    GestureDetector(
                      onTap: _showImageSourceDialog,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: _imageFile != null ? Colors.grey[100] : Colors.grey[50],
                          borderRadius: BorderRadius.circular(60),
                          border: Border.all(
                            color: _imageFile != null ? Colors.brown : Colors.grey.shade300,
                            width: _imageFile != null ? 3 : 2,
                          ),
                          boxShadow: _imageFile != null
                              ? [
                            BoxShadow(
                              color: Colors.brown.withOpacity(0.2),
                              spreadRadius: 2,
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ]
                              : [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              spreadRadius: 1,
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: _imageFile != null
                            ? ClipRRect(
                          borderRadius: BorderRadius.circular(60),
                          child: Image.file(
                            _imageFile!,
                            fit: BoxFit.cover,
                            width: 120,
                            height: 120,
                          ),
                        )
                            : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add,
                              size: 40,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Add Photo',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _imageFile != null
                          ? 'Tap to change photo'
                          : 'Tap to add a profile photo',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (_imageFile != null) ...[
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            _imageFile = null;
                          });
                        },
                        icon: const Icon(Icons.delete, size: 16),
                        label: const Text('Remove Photo'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red[600],
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 30),
              TextField(
                controller: usernameController,
                decoration: InputDecoration(
                  labelText: 'Username',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: selectedRole,
                decoration: InputDecoration(
                  labelText: 'Role',
                  prefixIcon: const Icon(Icons.admin_panel_settings),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: 'admin', child: Text('Admin')),
                  DropdownMenuItem(value: 'moderator', child: Text('Moderator')),
                ],
                onChanged: (value) {
                  setState(() {
                    selectedRole = value!;
                  });
                },
              ),
              const SizedBox(height: 20),
              TextField(
                controller: passwordController,
                obscureText: obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscurePassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        obscurePassword = !obscurePassword;
                      });
                    },
                  ),
                ),
              ),
              // Password validation warning
              if (passwordController.text.isNotEmpty)
                _buildPasswordErrorWidget(passwordErrors),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: addAdminProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.brown[400],
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Add Profile',
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}