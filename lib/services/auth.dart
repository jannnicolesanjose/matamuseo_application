import 'package:matamuseo/models/user.dart';
import 'package:matamuseo/services/database.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:emailjs/emailjs.dart';
import 'dart:io';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Create user object based on Firebase User
  VisitorUser? _userFromFirebaseUser(User? firebaseUser) {
    return firebaseUser != null ? VisitorUser(uid: firebaseUser.uid) : null;
  }

  // Auth change user stream
  Stream<VisitorUser?> get user {
    return _auth.authStateChanges().map(_userFromFirebaseUser);
  }

  // Default admin credentials
  static const String defaultAdminUsername = 'admin';
  static const String defaultAdminPassword = 'MDLSadmin@2025';

  // Check if default admin exists in Firestore
  Future<bool> _defaultAdminExists() async {
    try {
      final doc = await _firestore
          .collection('museo_admin')
          .doc('main_admin')
          .get();
      return doc.exists;
    } catch (e) {
      print('Error checking default admin: $e');
      return false;
    }
  }

  // Create default admin if it doesn't exist
  Future<void> _createDefaultAdmin() async {
    try {
      await _firestore.collection('museo_admin').doc('main_admin').set({
        'username': defaultAdminUsername,
        'password': defaultAdminPassword,
        'email': 'museodlsmail@gmail.com', // Set a default email for password reset
        'imgUrl': '',
        'role': 'main_admin',
        'createdAt': FieldValue.serverTimestamp(),
      });
      print('Default admin created successfully');
    } catch (e) {
      print('Error creating default admin: $e');
    }
  }

  // Admin sign in with username/email and password
  Future<Map<String, dynamic>?> signInAdmin(String usernameOrEmail, String password) async {
    try {
      print('Attempting to sign in admin: $usernameOrEmail');

      // Check if default admin exists, create if not
      if (!await _defaultAdminExists()) {
        print('Default admin does not exist, creating...');
        await _createDefaultAdmin();
      } else {
        print('Default admin exists');
      }

      // Query the museo_admin collection - try both username and email
      print('Querying museo_admin collection...');
      QuerySnapshot querySnapshot;

      // First try username
      querySnapshot = await _firestore
          .collection('museo_admin')
          .where('username', isEqualTo: usernameOrEmail)
          .where('password', isEqualTo: password)
          .limit(1)
          .get();

      // If no results with username, try email
      if (querySnapshot.docs.isEmpty) {
        querySnapshot = await _firestore
            .collection('museo_admin')
            .where('email', isEqualTo: usernameOrEmail)
            .where('password', isEqualTo: password)
            .limit(1)
            .get();
      }

      print('Query returned ${querySnapshot.docs.length} documents');

      if (querySnapshot.docs.isNotEmpty) {
        final adminData = querySnapshot.docs.first.data() as Map<String, dynamic>;
        adminData['id'] = querySnapshot.docs.first.id;

        print('Login successful for user: $usernameOrEmail');

        // Log successful login
        await _logLoginAttempt(usernameOrEmail, true);

        return adminData;
      } else {
        // Fallback path: try Firebase Auth sign-in in case password was reset via email link
        print('No matching admin found in Firestore using stored password. Trying Firebase Auth for: $usernameOrEmail');

        // Resolve email to use with Firebase Auth
        String? resolvedEmail;
        if (usernameOrEmail.contains('@')) {
          resolvedEmail = usernameOrEmail;
        } else {
          // Look up email by username
          final byUsername = await _firestore
              .collection('museo_admin')
              .where('username', isEqualTo: usernameOrEmail)
              .limit(1)
              .get();
          if (byUsername.docs.isNotEmpty) {
            resolvedEmail = (byUsername.docs.first.data() as Map<String, dynamic>)['email'] as String?;
          }
        }

        if (resolvedEmail == null || resolvedEmail.isEmpty) {
          print('Could not resolve email for: $usernameOrEmail');
          await _logLoginAttempt(usernameOrEmail, false, 'Invalid username/email or password');
          return null;
        }

        try {
          // Attempt Firebase Auth sign-in with provided password
          final credential = await _auth.signInWithEmailAndPassword(email: resolvedEmail, password: password);
          final firebaseUser = credential.user;
          if (firebaseUser == null) {
            print('Firebase Auth returned null user for: $resolvedEmail');
            await _auth.signOut();
            await _logLoginAttempt(usernameOrEmail, false, 'Invalid username/email or password');
            return null;
          }

          // Find corresponding admin document by firebaseUid, then by email as fallback
          DocumentSnapshot<Map<String, dynamic>>? adminDocSnapshot;
          final byUid = await _firestore
              .collection('museo_admin')
              .where('firebaseUid', isEqualTo: firebaseUser.uid)
              .limit(1)
              .get();
          if (byUid.docs.isNotEmpty) {
            adminDocSnapshot = await _firestore.collection('museo_admin').doc(byUid.docs.first.id).get();
          } else {
            final byEmail = await _firestore
                .collection('museo_admin')
                .where('email', isEqualTo: resolvedEmail)
                .limit(1)
                .get();
            if (byEmail.docs.isNotEmpty) {
              adminDocSnapshot = await _firestore.collection('museo_admin').doc(byEmail.docs.first.id).get();
            }
          }

          if (adminDocSnapshot == null || !adminDocSnapshot.exists) {
            print('No admin document found for Firebase user/email: $resolvedEmail');
            await _auth.signOut();
            await _logLoginAttempt(usernameOrEmail, false, 'Account exists but admin record not found');
            return null;
          }

          // Update Firestore password to match the newly used one
          final adminDocId = adminDocSnapshot.id;
          await _firestore.collection('museo_admin').doc(adminDocId).update({
            'password': password,
            'updatedAt': FieldValue.serverTimestamp(),
            if ((adminDocSnapshot.data()?['firebaseUid'] as String?) == null) 'firebaseUid': firebaseUser.uid,
          });

          // Prepare return data
          final adminData = adminDocSnapshot.data()!..addAll({'id': adminDocId});

          // Keep existing app flow intact: sign out of FirebaseAuth to avoid unexpected auth state
          await _auth.signOut();

          print('Firebase Auth login succeeded and Firestore password synced for: $resolvedEmail');
          await _logLoginAttempt(usernameOrEmail, true);
          return adminData;
        } catch (e) {
          print('Firebase Auth sign-in failed for $resolvedEmail: $e');
          await _logLoginAttempt(usernameOrEmail, false, 'Invalid username/email or password');
          return null;
        }
      }
    } catch (e) {
      print('Admin sign in error: $e');
      // Log failed login
      await _logLoginAttempt(usernameOrEmail, false, 'System error: ${e.toString()}');
      return null;
    }
  }

  // Log login attempts
  Future<void> _logLoginAttempt(String username, bool success, [String? errorMessage]) async {
    try {
      // Create a simple document with auto-generated ID to avoid complex queries
      await _firestore.collection('admin_logs').add({
        'username': username,
        'success': success,
        'timestamp': FieldValue.serverTimestamp(),
        'ipAddress': 'Unknown', // In a real app, you'd get the actual IP
        'userAgent': 'Flutter App', // In a real app, you'd get the actual user agent
        if (errorMessage != null) 'errorMessage': errorMessage,
      });
    } catch (e) {
      print('Error logging login attempt: $e');
      // Don't throw the error to avoid breaking the login flow
    }
  }

  // Get admin logs (simple query without complex filters)
  Stream<QuerySnapshot> getAdminLogs() {
    return _firestore
        .collection('admin_logs')
        .orderBy('timestamp', descending: true)
        .limit(100) // Limit to last 100 logs to avoid performance issues
        .snapshots();
  }

  // Get admin logs for a specific username (simple query)
  Stream<QuerySnapshot> getAdminLogsByUsername(String username) {
    return _firestore
        .collection('admin_logs')
        .where('username', isEqualTo: username)
        .orderBy('timestamp', descending: true)
        .limit(50) // Limit to last 50 logs for this user
        .snapshots();
  }

  // Sign in with email & password (for regular users)
  Future<VisitorUser?> signInWithEmailandPassword(String email,
      String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? firebaseUser = result.user;
      return _userFromFirebaseUser(firebaseUser);
    } catch (e) {
      print('Log In Error: $e');
      return null;
    }
  }

  // Register with email & password
  Future<VisitorUser?> registerWithEmailandPassword(String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? firebaseUser = result.user;

      if (firebaseUser != null) {
        print('Register succeeded for UID: ${firebaseUser.uid}');
        await DatabaseService(uid: firebaseUser.uid).updateUserData(
          email, // Use the provided email
          password, // Use the provided password
        );
        print('Firestore updateUserData called!');

        return _userFromFirebaseUser(firebaseUser); // Return the user
      }

      return null;
    } catch (e) {
      print('Registration Failed: $e');
      return null;
    }
  }


  // Upload image to Firebase Storage
  Future<String?> uploadImage(File imageFile, String path) async {
    try {
      final ref = _storage.ref().child(path);
      final uploadTask = await ref.putFile(imageFile);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }

  // Create new admin
  Future<bool> createAdmin({
    required String username,
    required String password,
    required String email,
    required String role,
    String imgUrl = '',
    File? imageFile,
  }) async {
    try {
      print('Creating admin with username: $username');

      // Check if username already exists
      final existingAdmin = await _firestore
          .collection('museo_admin')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (existingAdmin.docs.isNotEmpty) {
        print('Username already exists');
        return false;
      }

      // Check if email already exists in Firestore
      final existingEmail = await _firestore
          .collection('museo_admin')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (existingEmail.docs.isNotEmpty) {
        print('Email already exists');
        return false;
      }

      String finalImgUrl = imgUrl;

      // Upload image if provided
      if (imageFile != null) {
        final imagePath = 'admin_images/${DateTime.now().millisecondsSinceEpoch}_$username.jpg';
        final uploadedUrl = await uploadImage(imageFile, imagePath);
        if (uploadedUrl != null) {
          finalImgUrl = uploadedUrl;
        }
      }

      // Create Firebase Auth account first
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user == null) {
        print('Failed to create Firebase Auth user');
        return false;
      }

      // Create admin document with Firebase Auth UID as document ID
      await _firestore.collection('museo_admin').doc(userCredential.user!.uid).set({
        'username': username,
        'password': password, // Keep for backward compatibility
        'email': email,
        'imgUrl': finalImgUrl,
        'role': role,
        'firebaseUid': userCredential.user!.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // IMPORTANT: Sign out immediately to prevent auto-login during admin creation
      await _auth.signOut();

      print('Admin created successfully with Firebase UID: ${userCredential.user!.uid}');
      return true;
    } catch (e) {
      print('Error creating admin: $e');
      return false;
    }
  }

  // Update admin information
  Future<bool> updateAdmin({
    required String adminId,
    String? username,
    String? password,
    String? email,
    String? imgUrl,
    String? role,
    File? imageFile,
  }) async {
    try {
      Map<String, dynamic> updateData = {};

      if (username != null) updateData['username'] = username;
      if (password != null) updateData['password'] = password;
      if (email != null) updateData['email'] = email;
      if (role != null) updateData['role'] = role;

      // Handle image upload
      if (imageFile != null) {
        final imagePath = 'admin_images/${DateTime.now().millisecondsSinceEpoch}_$adminId.jpg';
        final uploadedUrl = await uploadImage(imageFile, imagePath);
        if (uploadedUrl != null) {
          updateData['imgUrl'] = uploadedUrl;
        }
      } else if (imgUrl != null) {
        updateData['imgUrl'] = imgUrl;
      }

      updateData['updatedAt'] = FieldValue.serverTimestamp();

      // Get current admin data for Firebase Auth operations
      final adminDoc = await _firestore.collection('museo_admin').doc(adminId).get();
      if (adminDoc.exists) {
        final adminData = adminDoc.data()!;
        final currentEmail = adminData['email'] as String?;
        final firebaseUid = adminData['firebaseUid'] as String?;

        // If email is being updated, we need to handle Firebase Auth
        if (email != null && currentEmail != email) {
          // Email is being changed, create new Firebase Auth account
          try {
            UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
              email: email,
              password: password ?? adminData['password'] ?? 'tempPassword123!',
            );

            // Update with new Firebase UID
            updateData['firebaseUid'] = userCredential.user!.uid;

            // Sign out to prevent auto-login
            await _auth.signOut();

            print('New Firebase Auth account created for updated email: $email');
          } catch (e) {
            if (e.toString().contains('email-already-in-use')) {
              print('Email already exists in Firebase Auth, proceeding with update');
            } else {
              print('Error creating Firebase Auth account for new email: $e');
              return false;
            }
          }
        }

        // If password is being updated and Firebase Auth account exists, update it too
        if (password != null && firebaseUid != null && currentEmail != null) {
          try {
            // Sign in with current password to update
            final currentPassword = adminData['password'] as String? ?? 'tempPassword123!';
            UserCredential userCredential = await _auth.signInWithEmailAndPassword(
              email: currentEmail,
              password: currentPassword,
            );

            // Update password in Firebase Auth
            await userCredential.user!.updatePassword(password);

            // Sign out to prevent auto-login
            await _auth.signOut();

            print('Password updated in both Firestore and Firebase Auth for admin: $adminId');
          } catch (e) {
            print('Error updating Firebase Auth password: $e');
            // Still proceed with Firestore update
          }
        }
      }

      await _firestore
          .collection('museo_admin')
          .doc(adminId)
          .update(updateData);
      return true;
    } catch (e) {
      print('Error updating admin: $e');
      return false;
    }
  }

  // Get all admins
  Stream<QuerySnapshot> get admins {
    return _firestore.collection('museo_admin').snapshots();
  }

  // Delete admin
  Future<bool> deleteAdmin(String adminId) async {
    try {
      await _firestore.collection('museo_admin').doc(adminId).delete();
      return true;
    } catch (e) {
      print('Error deleting admin: $e');
      return false;
    }
  }

  // Send password reset email using Firebase Auth
  Future<bool> sendPasswordResetOTP(String email) async {
    try {
      print('Searching for admin with email: $email');

      // Check if admin exists with this email in Firestore
      final querySnapshot = await _firestore
          .collection('museo_admin')
          .where('email', isEqualTo: email)
          .where('email', isNotEqualTo: '') // Exclude empty emails
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        print('No admin found with email: $email');
        return false;
      }

      final adminData = querySnapshot.docs.first.data();
      print('Found admin: ${adminData['username']} with email: ${adminData['email']}');

      // Check if Firebase Auth account exists for this email
      try {
        // Try to send password reset email using Firebase Auth
        await _auth.sendPasswordResetEmail(email: email);
        print('Password reset email sent successfully to $email');
        return true;
      } catch (e) {
        print('Error sending password reset email: $e');

        // If Firebase Auth account doesn't exist, create it first
        if (e.toString().contains('user-not-found')) {
          print('Firebase Auth account not found, creating one...');

          try {
            // Create Firebase Auth account with current password
            final password = adminData['password'] as String? ?? 'tempPassword123!';
            UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
              email: email,
              password: password,
            );

            // Update admin document with Firebase UID
            await _firestore.collection('museo_admin').doc(querySnapshot.docs.first.id).update({
              'firebaseUid': userCredential.user!.uid,
              'updatedAt': FieldValue.serverTimestamp(),
            });

            // Sign out immediately to prevent auto-login
            await _auth.signOut();

            // Now send password reset email
            await _auth.sendPasswordResetEmail(email: email);
            print('Firebase Auth account created and password reset email sent to $email');
            return true;
          } catch (createError) {
            print('Error creating Firebase Auth account: $createError');
            return false;
          }
        } else {
          // Other Firebase Auth errors
          print('Firebase Auth error: $e');
          return false;
        }
      }
    } catch (e) {
      print('Error in password reset process: $e');
      return false;
    }
  }

  // Send OTP via email using a simple HTTP service
  Future<bool> _sendOTPEmail(String email, String otp, String username) async {
    try {
      // Using EmailJS or similar service - you'll need to replace with your preferred email service
      // For now, we'll use a simple approach with a cloud function

      // Option 1: Use EmailJS (free tier available)
      // You can sign up at https://www.emailjs.com/
      // Replace with your EmailJS service details

      // Option 2: Use a cloud function (recommended for production)
      // This would call a Firebase Function that sends the email

      // For demonstration, I'll show how to use EmailJS
      final response = await _sendEmailViaService(email, otp, username);
      return response;

    } catch (e) {
      print('Error sending email: $e');
      return false;
    }
  }

  // Email sending implementation - Multiple options available
  Future<bool> _sendEmailViaService(String email, String otp, String username) async {
    try {
      // Option 1: EmailJS (Recommended for easy setup)
      return await _sendEmailViaEmailJS(email, otp, username);

    } catch (e) {
      print('Error in email service: $e');

      // Fallback: Print OTP to console for development/testing
      print('=== FALLBACK: OTP FOR TESTING ===');
      print('To: $email');
      print('Subject: Password Reset OTP - MataMuseo Admin');
      print('Body:');
      print('Hello $username,');
      print('');
      print('You requested a password reset for your MataMuseo Admin account.');
      print('Your OTP code is: $otp');
      print('');
      print('This code will expire in 5 minutes.');
      print('If you did not request this, please ignore this email.');
      print('================================');

      // Return true so the flow continues (OTP is still stored in Firestore)
      return true;
    }
  }

  // EmailJS implementation
  Future<bool> _sendEmailViaEmailJS(String email, String otp, String username) async {
    try {
      // EmailJS configuration - Replace with your actual credentials
      const String serviceId = 'YOUR_SERVICE_ID'; // Get from EmailJS dashboard
      const String templateId = 'YOUR_TEMPLATE_ID'; // Get from EmailJS dashboard
      const String publicKey = 'YOUR_PUBLIC_KEY'; // Get from EmailJS dashboard

      // Check if credentials are set
      if (serviceId == 'YOUR_SERVICE_ID' || templateId == 'YOUR_TEMPLATE_ID' || publicKey == 'YOUR_PUBLIC_KEY') {
        print('EmailJS credentials not configured. Please set up EmailJS first.');
        throw Exception('EmailJS not configured');
      }

      // Initialize EmailJS with Options
      init(Options(publicKey: publicKey));

      // Prepare email parameters
      Map<String, dynamic> templateParams = {
        'to_email': email,
        'to_name': username,
        'otp_code': otp,
        'app_name': 'MataMuseo Admin',
        'expiry_time': '5 minutes',
      };

      // Send email using the correct API
      await send(
        serviceId,
        templateId,
        templateParams,
      );

      print('Email sent successfully to $email via EmailJS');
      return true;

    } catch (e) {
      print('Error sending email via EmailJS: $e');
      throw e; // Re-throw to trigger fallback
    }
  }

  // Alternative: Simple HTTP email service (if you have your own email API)
  Future<bool> _sendEmailViaHTTP(String email, String otp, String username) async {
    try {
      // This is a placeholder for HTTP-based email services
      // You can use services like:
      // - SendGrid API
      // - Mailgun API
      // - AWS SES API
      // - Your own email server API

      // Example with a hypothetical email API:
      /*
      final response = await http.post(
        Uri.parse('https://your-email-api.com/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'to': email,
          'subject': 'Password Reset OTP - MataMuseo Admin',
          'body': 'Your OTP code is: $otp',
          'template': 'password_reset',
          'variables': {
            'username': username,
            'otp': otp,
            'expiry': '5 minutes'
          }
        }),
      );

      if (response.statusCode == 200) {
        print('Email sent successfully via HTTP API');
        return true;
      } else {
        throw Exception('HTTP API returned ${response.statusCode}');
      }
      */

      // For now, throw exception to trigger fallback
      throw Exception('HTTP email service not implemented');

    } catch (e) {
      print('Error sending email via HTTP: $e');
      throw e;
    }
  }

  // Verify OTP
  Future<bool> verifyOTP(String email, String otp) async {
    try {
      final doc = await _firestore
          .collection('password_reset_otps')
          .doc(email)
          .get();

      if (!doc.exists) {
        return false;
      }

      final data = doc.data()!;
      final storedOTP = data['otp'] as String;
      final expiresAt = (data['expiresAt'] as Timestamp).toDate();
      final used = data['used'] as bool;

      if (used || DateTime.now().isAfter(expiresAt)) {
        return false;
      }

      return storedOTP == otp;
    } catch (e) {
      print('Error verifying OTP: $e');
      return false;
    }
  }

  // Reset password - This now updates both Firebase Auth and Firestore
  Future<bool> resetPassword(String email, String newPassword) async {
    try {
      // Find admin by email
      final querySnapshot = await _firestore
          .collection('museo_admin')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        print('No admin found with email: $email');
        return false;
      }

      final adminData = querySnapshot.docs.first.data();
      final adminId = querySnapshot.docs.first.id;
      final firebaseUid = adminData['firebaseUid'] as String?;

      // Update password in Firestore
      await _firestore.collection('museo_admin').doc(adminId).update({
        'password': newPassword,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // If Firebase Auth account exists, update password there too
      if (firebaseUid != null) {
        try {
          // Sign in with current password to update
          final currentPassword = adminData['password'] as String? ?? 'tempPassword123!';
          UserCredential userCredential = await _auth.signInWithEmailAndPassword(
            email: email,
            password: currentPassword,
          );

          // Update password in Firebase Auth
          await userCredential.user!.updatePassword(newPassword);

          // Sign out to prevent auto-login
          await _auth.signOut();

          print('Password updated in both Firestore and Firebase Auth');
        } catch (e) {
          print('Error updating Firebase Auth password: $e');
          // Still return true since Firestore was updated
        }
      }

      print('Password reset successfully for admin: $email');
      return true;
    } catch (e) {
      print('Error resetting password: $e');
      return false;
    }
  }


  // Migrate existing admin accounts to Firebase Auth (one-time migration)
  Future<bool> migrateExistingAdminToFirebaseAuth(String adminId) async {
    try {
      final doc = await _firestore.collection('museo_admin').doc(adminId).get();

      if (!doc.exists) {
        print('Admin document not found: $adminId');
        return false;
      }

      final adminData = doc.data()!;
      final email = adminData['email'] as String?;
      final password = adminData['password'] as String?;
      final firebaseUid = adminData['firebaseUid'] as String?;

      if (email == null || email.isEmpty || password == null) {
        print('Admin missing email or password: $adminId');
        return false;
      }

      // Skip if already migrated
      if (firebaseUid != null) {
        print('Admin $adminId already has Firebase Auth account');
        return true;
      }

      // Create Firebase Auth account
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Update admin document with Firebase UID
      await _firestore.collection('museo_admin').doc(adminId).update({
        'firebaseUid': userCredential.user!.uid,
        'migratedAt': FieldValue.serverTimestamp(),
      });

      // Sign out to prevent auto-login
      await _auth.signOut();

      print('Successfully migrated admin $adminId to Firebase Auth');
      return true;
    } catch (e) {
      if (e.toString().contains('email-already-in-use')) {
        print('Email already exists in Firebase Auth for admin $adminId');
        return true;
      } else {
        print('Error migrating admin to Firebase Auth: $e');
        return false;
      }
    }
  }

  // Sign out
  Future<void> signOut(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text('Confirm Logout'),
            content: const Text('Are you sure you want to log out?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.of(context).pop(); // Close the dialog
                  Navigator.popUntil(context, (route) =>
                  route.isFirst); // Navigate to the first screen
                  try {
                    await _auth.signOut(); // Sign out
                  } catch (e) {
                    print('Sign-out error: ${e.toString()}');
                  }
                },
                child: const Text(
                    'Logout', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
    );
  }

  Future migrateAdminToFirebaseAuth(String id) async {}
}



