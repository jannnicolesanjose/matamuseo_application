import 'dart:io';
import 'package:flutter/material.dart';
import 'package:matamuseo/services/auth.dart';
import 'package:image_picker/image_picker.dart';

class EditAdminProfileScreen extends StatefulWidget {
  final String docId;
  final String currentUsername;
  final String currentEmail;
  final String currentPassword;
  final String currentImageUrl;
  final String currentRole;

  const EditAdminProfileScreen({
    super.key,
    required this.docId,
    required this.currentUsername,
    required this.currentEmail,
    required this.currentPassword,
    required this.currentImageUrl,
    required this.currentRole,
  });

  @override
  State<EditAdminProfileScreen> createState() => _EditAdminProfileScreenState();
}

class _EditAdminProfileScreenState extends State<EditAdminProfileScreen> {
  final AuthService _auth = AuthService();
  late TextEditingController usernameController;
  late TextEditingController emailController;
  late TextEditingController passwordController;
  late FocusNode usernameFocusNode;
  late FocusNode emailFocusNode;
  late FocusNode passwordFocusNode;
  bool obscurePassword = false;
  File? selectedImage;
  String? imageUrl;
  late String selectedRole;

  bool hasTextChanged = false;

  bool get isChanged {
    return usernameController.text != widget.currentUsername ||
        emailController.text != widget.currentEmail ||
        passwordController.text != widget.currentPassword ||
        selectedRole != widget.currentRole ||
        selectedImage != null ||
        hasTextChanged;
  }

  // START: Enhanced Password Validation Logic
  List<String> _validatePassword(String? val) {
    final List<String> errors = [];
    if (val == null || val.isEmpty) {
      // If the field is empty, don't show any specific strength errors here, just proceed.
      // The updateProfile function handles an empty string as "no change".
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


  @override
  void initState() {
    super.initState();
    usernameController = TextEditingController(text: widget.currentUsername);
    emailController = TextEditingController(text: widget.currentEmail);
    passwordController = TextEditingController(text: widget.currentPassword);
    imageUrl = widget.currentImageUrl;
    selectedRole = widget.currentRole;

    usernameFocusNode = FocusNode();
    emailFocusNode = FocusNode();
    passwordFocusNode = FocusNode();

    usernameFocusNode.addListener(() {
      if (!usernameFocusNode.hasFocus) {
        if (usernameController.text != widget.currentUsername) {
          setState(() => hasTextChanged = true);
        }
      }
    });

    emailFocusNode.addListener(() {
      if (!emailFocusNode.hasFocus) {
        if (emailController.text != widget.currentEmail) {
          setState(() => hasTextChanged = true);
        }
      }
    });

    passwordFocusNode.addListener(() {
      if (!passwordFocusNode.hasFocus) {
        if (passwordController.text != widget.currentPassword) {
          setState(() => hasTextChanged = true);
        }
      }
    });

    // Add listener to password controller for real-time validation
    passwordController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    usernameFocusNode.dispose();
    emailFocusNode.dispose();
    passwordFocusNode.dispose();
    super.dispose();
  }

  Future<void> _showImageSourceDialog() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select Image Source'),
          content: const Text('Choose how you want to update the profile image'),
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
    final picked = await ImagePicker().pickImage(source: source);
    if (picked != null) {
      setState(() {
        selectedImage = File(picked.path);
      });
    }
  }

  Future<void> updateProfile() async {
    // Check if the password was modified AND if it fails validation
    if (passwordController.text.isNotEmpty) {
      final passwordErrors = _validatePassword(passwordController.text);
      if (passwordErrors.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Password strength failed. Required: ${passwordErrors.join(', ')}'),
            duration: const Duration(seconds: 4),
          ),
        );
        return;
      }
    }

    final success = await _auth.updateAdmin(
      adminId: widget.docId,
      username: usernameController.text,
      password: passwordController.text,
      email: emailController.text,
      role: selectedRole,
      imageFile: selectedImage,
    );

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Admin profile updated successfully!')),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update admin profile')),
      );
    }
  }

  Future<void> confirmCancel() async {
    if (!isChanged) {
      Navigator.pop(context);
      return;
    }

    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard Changes?'),
        content:
        const Text('Are you sure you want to exit without saving changes?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Stay')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Exit')),
        ],
      ),
    );

    if (shouldExit == true) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileImage = selectedImage != null
        ? FileImage(selectedImage!)
        : (imageUrl != null && imageUrl!.isNotEmpty
        ? NetworkImage(imageUrl!) as ImageProvider
        : null);

    final passwordErrors = _validatePassword(passwordController.text);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.brown,
        foregroundColor: Colors.white,
        title: const Text(
          'Edit Admin Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 16),
              // Profile Image Section - Moved to top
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
                          color: profileImage != null ? Colors.grey[100] : Colors.grey[50],
                          borderRadius: BorderRadius.circular(60),
                          border: Border.all(
                            color: profileImage != null ? Colors.brown : Colors.grey.shade300,
                            width: profileImage != null ? 3 : 2,
                          ),
                          boxShadow: profileImage != null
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
                        child: profileImage != null
                            ? ClipRRect(
                          borderRadius: BorderRadius.circular(60),
                          child: Image(
                            image: profileImage,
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
                      profileImage != null
                          ? 'Tap to change photo'
                          : 'Tap to add a profile photo',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (profileImage != null) ...[
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            selectedImage = null;
                            imageUrl = '';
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
              const SizedBox(height: 28),
              TextField(
                controller: usernameController,
                focusNode: usernameFocusNode,
                decoration: InputDecoration(
                  labelText: 'Username',
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey[100],
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: emailController,
                focusNode: emailFocusNode,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey[100],
                ),
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: selectedRole,
                decoration: InputDecoration(
                  labelText: 'Role',
                  prefixIcon: const Icon(Icons.admin_panel_settings),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey[100],
                ),
                items: const [
                  DropdownMenuItem(value: 'main_admin', child: Text('Main Admin')),
                  DropdownMenuItem(value: 'admin', child: Text('Admin')),
                  DropdownMenuItem(value: 'moderator', child: Text('Moderator')),
                ],
                onChanged: (value) {
                  setState(() {
                    selectedRole = value!;
                    hasTextChanged = true;
                  });
                },
              ),
              const SizedBox(height: 20),
              TextField(
                controller: passwordController,
                focusNode: passwordFocusNode,
                obscureText: obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(obscurePassword
                        ? Icons.visibility_off
                        : Icons.visibility),
                    onPressed: () =>
                        setState(() => obscurePassword = !obscurePassword),
                  ),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey[100],
                ),
              ),
              // Password validation warning
              if (passwordController.text.isNotEmpty)
                _buildPasswordErrorWidget(passwordErrors),
              const SizedBox(height: 36),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: confirmCancel,
                    icon: const Icon(Icons.cancel),
                    label: const Text('Cancel'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7B4B41),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: updateProfile,
                    icon: const Icon(Icons.save),
                    label: const Text('Save'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7B4B41),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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