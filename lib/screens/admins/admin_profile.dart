import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:matamuseo/services/auth.dart';


class AdminProfiles extends StatefulWidget {
  final String? currentAdminRole;

  const AdminProfiles({super.key, this.currentAdminRole});

  @override
  State<AdminProfiles> createState() => _AdminProfilesState();
}

class _AdminProfilesState extends State<AdminProfiles> {
  final AuthService _auth = AuthService();
  bool _hasUnsavedChanges = false;

  // List of all 14 admin profile picture asset paths
  static final List<String> adminProfilePictures = [
    '1.png', '2.png', '3.png', '4.png', '5.png', '6.png',
    '7.png', '8.png', '9.png', '10.png', '11.png', '12.png', '13.png', '14.png'
  ].map((name) => 'assets/admin_images/$name').toList();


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

  // Custom validator for TextFormField that relies on the multi-line widget for feedback.
  // It only checks for emptiness since we cannot reliably display all errors here.
  String? _passwordValidator(String? val) {
    if (val == null || val.isEmpty) {
      // The multi-line error widget handles the strength message.
      return 'Password is required';
    }

    // Check validation against all rules. If errors exist, return a single generic error
    // to flag the form as invalid, but let the dedicated widget show the details.
    final errors = _validatePassword(val);
    if (errors.isNotEmpty) {
      // Return a placeholder error message. The actual details are shown below the field.
      // This is necessary to stop the form from submitting.
      return 'Please meet all password requirements listed below';
    }

    return null; // Valid
  }
  // END: Enhanced Password Validation Logic


  // Function to show the profile picture selection dialog using a GridView
  Future<String?> _showProfilePictureSelectionDialog(String? currentPictureUrl) async {
    return await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            'Select Profile Picture',
            style: TextStyle(
              color: Color(0xFF795548), // Brown color
              fontWeight: FontWeight.w600,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: MediaQuery.of(context).size.height * 0.5,
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1,
              ),
              itemCount: adminProfilePictures.length,
              itemBuilder: (context, index) {
                final picturePath = adminProfilePictures[index];
                final isSelected = picturePath == currentPictureUrl;

                return GestureDetector(
                  onTap: () {
                    Navigator.of(context).pop(picturePath);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.white,
                      border: Border.all(
                        color: isSelected ? const Color(0xFF795548) : Colors.grey.withOpacity(0.4),
                        width: isSelected ? 3 : 1,
                      ),
                      boxShadow: isSelected ? [
                        BoxShadow(
                          color: const Color(0xFF795548).withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ] : null,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        picturePath,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          // Fallback icon if the asset is missing
                          return Container(
                            color: Colors.grey[200],
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.person,
                              color: Colors.grey[400],
                              size: 32,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFF795548)),
              ),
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
        title: const Text('Admin Profiles'),
        backgroundColor: Colors.brown[500],
        foregroundColor: Colors.white,
        actions: [
          // Only show add button for main_admin
          if (widget.currentAdminRole == 'main_admin')
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _showCreateAdminDialog(),
            ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _auth.admins,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No admin profiles found'));
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final adminId = doc.id;
              final imgUrl = data['imgUrl'] ?? '';

              Widget profileImageWidget;

              if (imgUrl.isNotEmpty) {
                if (imgUrl.startsWith('assets/admin_images/')) {
                  // Local asset image selected by admin
                  profileImageWidget = ClipOval(
                    child: Image.asset(
                      imgUrl,
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(Icons.person, size: 25, color: Colors.brown[400]);
                      },
                    ),
                  );
                } else if (imgUrl.startsWith('http')) {
                  profileImageWidget = ClipOval(
                    child: Image.network(
                      imgUrl,
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(Icons.person, size: 25, color: Colors.brown[400]);
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                } else {
                  // Fallback for invalid/unknown URL format
                  profileImageWidget = Icon(Icons.person, size: 25, color: Colors.brown[400]);
                }
              } else {
                // Default icon for no image set
                profileImageWidget = Icon(Icons.person, size: 25, color: Colors.brown[400]);
              }


              return Card(
                margin: const EdgeInsets.all(8.0),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.brown[100],
                          border: Border.all(color: Colors.brown[300]!, width: 1),
                        ),
                        // Use the determined profileImageWidget
                        child: profileImageWidget,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data['username'] ?? 'No username',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.email,
                                  size: 14,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    data['email'] ?? 'Not set',
                                    style: TextStyle(
                                      color: Colors.grey[700],
                                      fontSize: 13,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.admin_panel_settings,
                                  size: 14,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  data['role'] ?? 'No role',
                                  style: TextStyle(
                                    color: Colors.grey[700],
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (widget.currentAdminRole == 'main_admin')
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _showEditAdminDialog(adminId, data),
                              iconSize: 22,
                              padding: const EdgeInsets.all(8),
                              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                            ),
                            if (data['role'] != 'main_admin')
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _showDeleteConfirmation(adminId, data['username']),
                                iconSize: 22,
                                padding: const EdgeInsets.all(8),
                                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showCreateAdminDialog() {
    final formKey = GlobalKey<FormState>();
    final usernameController = TextEditingController();
    final passwordController = TextEditingController();
    final emailController = TextEditingController();
    String selectedRole = 'admin';
    String? imageUrl;
    bool _obscurePassword = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final passwordErrors = _validatePassword(passwordController.text);

          return AlertDialog(
            title: const Text('Create New Admin'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Profile Image Preview Section
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      height: 100,
                      width: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.brown[100],
                        border: Border.all(color: Colors.brown[300]!, width: 2),
                      ),
                      child: imageUrl != null && imageUrl!.isNotEmpty
                          ? ClipOval(
                        child: Image.asset(
                          imageUrl!,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(Icons.person, size: 50, color: Colors.brown[400]);
                          },
                        ),
                      )
                          : Icon(
                        Icons.person,
                        size: 50,
                        color: Colors.brown[400],
                      ),
                    ),

                    // Button to select profile picture
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final String? selectedPath = await _showProfilePictureSelectionDialog(imageUrl);
                          if (selectedPath != null) {
                            setDialogState(() {
                              imageUrl = selectedPath;
                            });
                          }
                        },
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Select Profile Picture'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.brown[100],
                          foregroundColor: Colors.brown[900],
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Remove Image Button
                    if (imageUrl != null && imageUrl!.isNotEmpty)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            setDialogState(() {
                              imageUrl = null;
                            });
                          },
                          icon: const Icon(Icons.delete, color: Colors.red),
                          label: const Text('Remove Picture'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red[50],
                            foregroundColor: Colors.red[700],
                          ),
                        ),
                      ),

                    const SizedBox(height: 16),

                    // Form fields below
                    TextFormField(
                      controller: usernameController,
                      decoration: const InputDecoration(labelText: 'Username'),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Username is required';
                        }
                        return null;
                      },
                    ),
                    TextFormField(
                      controller: passwordController,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                          onPressed: () {
                            setDialogState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      obscureText: _obscurePassword,
                      // Apply new password validation
                      validator: _passwordValidator,
                      onChanged: (value) => setDialogState(() {}), // Trigger rebuild to update error widget
                    ),
                    // Multi-line password error widget
                    if (passwordController.text.isNotEmpty && passwordErrors.isNotEmpty)
                      _buildPasswordErrorWidget(passwordErrors),

                    TextFormField(
                      controller: emailController,
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Email is required';
                        }
                        if (!value.contains('@')) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                    ),
                    DropdownButtonFormField<String>(
                      value: selectedRole,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: const [
                        DropdownMenuItem(value: 'admin', child: Text('Admin')),
                        DropdownMenuItem(value: 'moderator', child: Text('Moderator')),
                      ],
                      onChanged: (value) {
                        setDialogState(() {
                          selectedRole = value!;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  // Manually force validation check
                  if (formKey.currentState!.validate()) {

                    final finalImgUrl = imageUrl ?? '';

                    final success = await _auth.createAdmin(
                      username: usernameController.text,
                      password: passwordController.text,
                      email: emailController.text,
                      role: selectedRole,
                      imgUrl: finalImgUrl,
                      imageFile: null,
                    );

                    if (success) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Admin created successfully')),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Failed to create admin')),
                      );
                    }
                  }
                },
                child: const Text('Create'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditAdminDialog(String adminId, Map<String, dynamic> data) {
    final formKey = GlobalKey<FormState>();
    final usernameController = TextEditingController(text: data['username'] ?? '');
    final passwordController = TextEditingController(text: data['password'] ?? '');
    final emailController = TextEditingController(text: data['email'] ?? '');
    String selectedRole = data['role'] ?? 'admin';
    String? imageUrl = data['imgUrl'];
    bool obscurePassword = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final passwordErrors = _validatePassword(passwordController.text);

          return WillPopScope(
            onWillPop: () async {
              if (_hasUnsavedChanges) {
                return await _showExitConfirmation();
              }
              return true;
            },
            child: AlertDialog(
              title: const Text('Edit Admin'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Profile Image Preview Section
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        height: 100,
                        width: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.brown[100],
                          border: Border.all(color: Colors.brown[300]!, width: 2),
                        ),
                        child: imageUrl != null && imageUrl!.isNotEmpty
                            ? ClipOval(
                          child: imageUrl!.startsWith('assets/admin_images/')
                              ? Image.asset(
                            imageUrl!,
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(Icons.person, size: 50, color: Colors.brown[400]);
                            },
                          )
                              : Image.network(
                            imageUrl!,
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(Icons.person, size: 50, color: Colors.brown[400]);
                            },
                          ),
                        )
                            : Icon(
                          Icons.person,
                          size: 50,
                          color: Colors.brown[400],
                        ),
                      ),

                      // Button to select profile picture
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final String? selectedPath = await _showProfilePictureSelectionDialog(imageUrl);
                            if (selectedPath != null) {
                              setDialogState(() {
                                imageUrl = selectedPath;
                                _hasUnsavedChanges = true;
                              });
                            }
                          },
                          icon: const Icon(Icons.photo_library),
                          label: const Text('Select Profile Picture'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.brown[100],
                            foregroundColor: Colors.brown[900],
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Remove Image Button
                      if (imageUrl != null && imageUrl!.isNotEmpty)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              setDialogState(() {
                                imageUrl = null;
                                _hasUnsavedChanges = true;
                              });
                            },
                            icon: const Icon(Icons.delete, color: Colors.red),
                            label: const Text('Remove Picture'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red[50],
                              foregroundColor: Colors.red[700],
                            ),
                          ),
                        ),

                      const SizedBox(height: 16),

                      // Form fields below
                      TextFormField(
                        controller: usernameController,
                        decoration: const InputDecoration(labelText: 'Username'),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Username is required';
                          }
                          return null;
                        },
                        onChanged: (value) => _hasUnsavedChanges = true,
                      ),
                      TextFormField(
                        controller: passwordController,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          suffixIcon: IconButton(
                            icon: Icon(obscurePassword ? Icons.visibility : Icons.visibility_off),
                            onPressed: () {
                              setDialogState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                          ),
                        ),
                        obscureText: obscurePassword,
                        // Apply new password validation
                        validator: _passwordValidator,
                        onChanged: (value) {
                          setDialogState(() {
                            _hasUnsavedChanges = true;
                          });
                        },
                      ),
                      // Multi-line password error widget
                      if (passwordController.text.isNotEmpty && passwordErrors.isNotEmpty)
                        _buildPasswordErrorWidget(passwordErrors),

                      TextFormField(
                        controller: emailController,
                        decoration: const InputDecoration(labelText: 'Email'),
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Email is required';
                          }
                          if (!value.contains('@')) {
                            return 'Enter a valid email';
                          }
                          return null;
                        },
                        onChanged: (value) => _hasUnsavedChanges = true,
                      ),
                      DropdownButtonFormField<String>(
                        value: selectedRole,
                        decoration: const InputDecoration(labelText: 'Role'),
                        items: const [
                          DropdownMenuItem(value: 'main_admin', child: Text('Main Admin')),
                          DropdownMenuItem(value: 'admin', child: Text('Admin')),
                          DropdownMenuItem(value: 'moderator', child: Text('Moderator')),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            selectedRole = value!;
                            _hasUnsavedChanges = true;
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    if (_hasUnsavedChanges) {
                      final shouldExit = await _showExitConfirmation();
                      if (shouldExit) {
                        Navigator.of(context).pop();
                      }
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {

                      // Save the new asset path (or old network URL/empty string) to the imgUrl field.
                      final finalImgUrl = imageUrl ?? '';

                      final success = await _auth.updateAdmin(
                        adminId: adminId,
                        username: usernameController.text,
                        password: passwordController.text,
                        email: emailController.text,
                        role: selectedRole,
                        imgUrl: finalImgUrl,
                        imageFile: null,
                      );

                      if (success) {
                        _hasUnsavedChanges = false;
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Admin updated successfully')),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Failed to update admin')),
                        );
                      }
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // NOTE: This function is required by the original design but was not included in the provided code for admin_profile.dart.
  // I am adding it here to support the multi-line error feedback.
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

  Future<bool> _showExitConfirmation() async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit without saving?'),
        content: const Text('You have unsaved changes. Are you sure you want to exit?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Exit'),
          ),
        ],
      ),
    ) ?? false;
  }

  void _showDeleteConfirmation(String adminId, String username) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Admin'),
        content: Text('Are you sure you want to delete admin "$username"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final success = await _auth.deleteAdmin(adminId);
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Admin deleted successfully')),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to delete admin')),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}