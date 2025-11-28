// --- MODIFIED CODE FOR authenticate.dart ---

import 'package:flutter/material.dart';
import 'package:matamuseo/screens/authentication/sign_in.dart';
import 'package:matamuseo/services/auth.dart';
import 'package:matamuseo/screens/admins/admin_screen.dart'; // AdminDashboardScreen is imported here

class Authenticate extends StatefulWidget {
  const Authenticate({super.key});

  @override
  _AuthenticateState createState() => _AuthenticateState();
}

class _AuthenticateState extends State<Authenticate> {
  final AuthService _auth = AuthService();
  bool _isLoading = true;
  bool _isAuthenticated = false;
  Map<String, dynamic>? _currentAdmin;

  @override
  void initState() {
    super.initState();
    _checkAuthentication();
  }

  Future<void> _checkAuthentication() async {
    // For now, we'll always show the sign-in screen
    // In a real app, you might want to check for stored credentials
    setState(() {
      _isLoading = false;
      _isAuthenticated = false;
    });
  }

  Future<void> _handleSignIn(String username, String password) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _auth.signInAdmin(username, password);

      if (result != null) {
        setState(() {
          _isAuthenticated = true;
          _currentAdmin = result;
          _isLoading = false;
        });

        // Navigate to Admin Dashboard, passing the determined role
        final adminRole = result['role'] as String? ?? 'admin';

        // Use pushReplacement with MaterialPageRoute to pass the role
        // This is necessary because all roles use the same AdminDashboardScreen,
        // which uses the role to determine permissions.
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => AdminDashboardScreen(
              currentAdminRole: adminRole, // Pass the correct role here
            ),
          ),
        );
      } else {
        setState(() {
          _isLoading = false;
        });
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid username or password'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_isAuthenticated) {
      // This should not be reached as we navigate away on successful auth
      return const Scaffold(
        body: Center(
          child: Text('Authenticated'),
        ),
      );
    }

    return SignIn();
  }
}