import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // <--- NEW: Import for SystemChrome
import 'package:matamuseo/screens/admins/admin_logs.dart';
import 'package:matamuseo/screens/admins/admin_profile.dart';
import 'package:matamuseo/screens/admins/relics_management.dart';
import 'package:matamuseo/screens/home/welcome.dart';
import 'package:matamuseo/services/auth.dart';

// 1. CONVERTED TO STATEFULWIDGET
class AdminDashboardScreen extends StatefulWidget {
  final String? currentAdminRole;

  const AdminDashboardScreen({super.key, this.currentAdminRole});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

// 2. CREATED THE STATE CLASS
class _AdminDashboardScreenState extends State<AdminDashboardScreen> {

  // 3. SET IMMERSIVE STICKY MODE ON INIT
  @override
  void initState() {
    super.initState();
    // Sets the app to full screen. System bars appear temporarily on a swipe
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  // 4. REVERT UI MODE ON DISPOSE
  @override
  void dispose() {
    // Revert to a standard full-screen mode when this screen is popped/removed.
    // This ensures other screens, like the WelcomeScreen, don't inherit the sticky mode.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              // Navigate to welcome page
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                    (route) => false,
              );
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Accessing currentAdminRole via 'widget.currentAdminRole' now
    return WillPopScope(
      onWillPop: () async {
        // Show logout confirmation when back button is pressed
        return await _showBackButtonDialog(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          backgroundColor: Colors.brown[500],
          foregroundColor: Colors.white,
          centerTitle: true,
          automaticallyImplyLeading: false,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => _confirmLogout(context),
            ),
          ],
        ),
        body: Container(
          color: Colors.white,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Admin Logs - For main_admin and admin (admin can only view, not delete)
                  if (widget.currentAdminRole == 'main_admin' || widget.currentAdminRole == 'admin') ...[
                    _dashboardCard(
                      context,
                      icon: Icons.assignment_outlined,
                      label: 'Admin Logs',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => AdminLogsScreen(
                          canDelete: widget.currentAdminRole == 'main_admin',
                        )),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                  // Admin Profiles - Only for main_admin and admin
                  if (widget.currentAdminRole == 'main_admin' || widget.currentAdminRole == 'admin') ...[
                    _dashboardCard(
                      context,
                      icon: Icons.person_outline,
                      label: 'Admin Profiles',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => AdminProfiles(currentAdminRole: widget.currentAdminRole)),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                  // Relics Management - For all roles
                  _dashboardCard(
                    context,
                    icon: Icons.museum_outlined,
                    label: 'Relics Management',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RelicsManagementScreen()),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dashboardCard(BuildContext context,
      {required IconData icon, required String label, required VoidCallback onTap}) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      elevation: 5,
      color: Colors.brown[400],
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 300,
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: Colors.white),
              const SizedBox(width: 20),
              Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _showBackButtonDialog(BuildContext context) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(true);
              // Navigate to welcome page
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                    (route) => false,
              );
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    ) ?? false;
  }
}