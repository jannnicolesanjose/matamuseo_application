import 'package:matamuseo/services/auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:matamuseo/services/database.dart';
import 'package:matamuseo/screens/admins/admin_screen.dart';
// Don't forget this!

class Home extends StatelessWidget {
  final AuthService _auth = AuthService();

  Home({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamProvider<QuerySnapshot?>.value(
      value: DatabaseService(uid: null).profiles,
      initialData: null,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Admin Dashboard'),
          backgroundColor: Colors.brown[500],
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: () async {
                await _auth.signOut(context);
              },
            ),
          ],
        ),
        body: AdminDashboardScreen(),
      ),
    );
  }
}

