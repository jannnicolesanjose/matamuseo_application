import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // <--- NEW: Import for SystemChrome
import 'package:matamuseo/screens/admins/add_admin.dart';
import 'package:matamuseo/screens/admins/edit_admin.dart';
import 'package:matamuseo/services/auth.dart';

class ViewAdminProfilesScreen extends StatefulWidget {
  const ViewAdminProfilesScreen({super.key});

  @override
  State<ViewAdminProfilesScreen> createState() => _ViewAdminProfilesScreenState();
}

class _ViewAdminProfilesScreenState extends State<ViewAdminProfilesScreen> {
  final AuthService _auth = AuthService();

  // 1. SET IMMERSIVE STICKY MODE ON INIT
  @override
  void initState() {
    super.initState();
    // Sets the app to full screen. System bars appear temporarily on a swipe
    // from the edge and then disappear for a second.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  // 2. REVERT UI MODE ON DISPOSE
  @override
  void dispose() {
    // Revert to a standard full-screen mode when this screen is popped/removed.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> deleteAdminProfile(String docId) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: const Text('Are you sure you want to delete this admin profile? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      final success = await _auth.deleteAdmin(docId);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Admin deleted successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete admin')),
        );
      }
    }
  }

  // Method to refresh the list when returning from the AddAdminProfileScreen
  void refreshAdminList() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Profiles'),
        backgroundColor: Colors.brown[500],
        foregroundColor: Colors.white,
        actions: [
          ElevatedButton.icon(
            onPressed: () async {
              // OPTIONAL: Restore system bars temporarily before navigating to a new screen
              // SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => AddAdminProfileScreen(onAdminAdded: refreshAdminList)),
              );
              // OPTIONAL: Re-enable immersive sticky mode when returning to this screen
              // SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
            },
            icon: const Icon(Icons.person_add_alt_1, color: Colors.brown),
            label: const Text('Add Admin'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.brown[50],
              foregroundColor: Colors.brown,
            ),
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _auth.admins,
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Something went wrong.'));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final admins = snapshot.data!.docs;
          if (admins.isEmpty) return const Center(child: Text('No admin profiles found.'));

          return ListView.builder(
            itemCount: admins.length,
            itemBuilder: (context, index) {
              final doc = admins[index];
              final data = doc.data() as Map<String, dynamic>;
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: data['imgUrl'] != null && data['imgUrl'].toString().isNotEmpty
                        ? NetworkImage(data['imgUrl'])
                        : null,
                    child: data['imgUrl'] == null || data['imgUrl'].toString().isEmpty
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  title: Text(data['username'] ?? 'No Username'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Email: ${data['email'] ?? 'Not set'}'),
                      Text('Role: ${data['role'] ?? 'No role'}'),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.green),
                        onPressed: () {
                          // OPTIONAL: Restore system bars temporarily before navigating
                          // SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => EditAdminProfileScreen(
                                docId: doc.id,
                                currentUsername: data['username'] ?? '',
                                currentEmail: data['email'] ?? '',
                                currentPassword: data['password'] ?? '',
                                currentImageUrl: data['imgUrl'] ?? '',
                                currentRole: data['role'] ?? 'admin',
                              ),
                            ),
                          );
                          // Note: immersiveSticky will be reapplied in the build method when the screen returns and is rebuilt.
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => deleteAdminProfile(doc.id),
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
}