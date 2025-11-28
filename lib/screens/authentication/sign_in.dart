import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matamuseo/services/auth.dart';
import 'package:matamuseo/screens/admins/admin_screen.dart';
import 'package:matamuseo/screens/authentication/forgot_password_screen.dart';
import 'dart:io';

class SignIn extends StatefulWidget {
  const SignIn({super.key});

  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  final AuthService _auth = AuthService();
  final _formKey = GlobalKey<FormState>();
  bool loading = false;

  String usernameOrEmail = '';
  String password = '';
  String error = '';
  bool _passwordVisible = false;

  // Simplified password validation logic for SIGN IN
  String? _validatePassword(String? val) {
    if (val == null || val.isEmpty) {
      return 'Enter a password';
    }
    // Optional: Keep minimum length check as a basic guardrail for sign-in
    if (val.length < 8) {
      return 'Password should be at least 8 characters';
    }
    return null; // Password is valid for sign-in
  }

  // New function to check for network connectivity
  Future<bool> _checkInternetConnection() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
        return true; // Connected
      }
      return false; // Not connected (shouldn't typically happen with lookup unless really blocked)
    } on SocketException catch (_) {
      return false; // Not connected
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.brown[500],
        elevation: 0.0,
        title: const Text(
          'Admin Log In',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: 20),
              Image.asset('assets/kisapmuseo.png', height: 150),
              const SizedBox(height: 20),
              Form(
                key: _formKey,
                child: Column(
                  children: <Widget>[
                    // Username/Email Field
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.2),
                            spreadRadius: 1,
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Username or Email',
                          border: InputBorder.none,
                        ),
                        validator: (val) => val == null || val.isEmpty
                            ? 'Enter a username or email'
                            : null,
                        onChanged: (val) {
                          setState(() => usernameOrEmail = val);
                        },
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Password Field
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.2),
                            spreadRadius: 1,
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextFormField(
                        decoration: InputDecoration(
                          labelText: 'Password',
                          border: InputBorder.none,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _passwordVisible
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () {
                              setState(() {
                                _passwordVisible = !_passwordVisible;
                              });
                            },
                          ),
                        ),
                        // Using the simplified validation function
                        validator: _validatePassword,
                        obscureText: !_passwordVisible,
                        onChanged: (val) {
                          setState(() => password = val);
                        },
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Forgot Password Link
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ForgotPasswordScreen(),
                            ),
                          );
                        },
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(
                            color: Colors.brown,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Login Button
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.brown[400],
                        padding: const EdgeInsets.symmetric(
                            horizontal: 50, vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: loading ? null : () async { // Disable button while loading
                        if (_formKey.currentState!.validate()) {
                          setState(() {
                            loading = true;
                            error = '';
                          });

                          // NEW: Check for internet connection first
                          bool isConnected = await _checkInternetConnection();
                          if (!isConnected) {
                            setState(() {
                              error = 'Please check your internet connection.';
                              loading = false;
                            });
                            // Optional: Show a dialog/snackbar for a more prominent alert
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Connection failed. Please check your internet.'),
                                duration: Duration(seconds: 3),
                              ),
                            );
                            return; // Stop execution if no internet
                          }


                          try {
                            dynamic result = await _auth.signInAdmin(usernameOrEmail, password);

                            if (result != null) {
                              // Successfully signed in as admin
                              // Navigate to admin dashboard with role
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => AdminDashboardScreen(
                                    currentAdminRole: result['role'],
                                  ),
                                ),
                              );
                            } else {
                              // Failed to sign in (Incorrect username/email or password)
                              setState(() {
                                error = 'Incorrect username/email or password.';
                                loading = false;
                              });
                            }
                          } on FirebaseAuthException catch (e) {
                            // Handle specific Firebase Auth errors if needed
                            setState(() {
                              error = 'Login failed. Please check your credentials.';
                              loading = false;
                            });
                          } catch (e) {
                            // Catch other unforeseen errors
                            setState(() {
                              error = 'An unexpected error occurred during login.';
                              loading = false;
                            });
                          }
                        }
                      },
                      child: loading
                          ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                      )
                          : const Text(
                        'Login',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),

                    const SizedBox(height: 12),
                    Text(
                      error,
                      style: const TextStyle(color: Colors.red, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}