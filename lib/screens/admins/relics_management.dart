import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:matamuseo/screens/admins/add_relics.dart';
import 'package:matamuseo/screens/admins/view_relics.dart';

// 1. CONVERTED TO STATEFULWIDGET
class RelicsManagementScreen extends StatefulWidget {
  const RelicsManagementScreen({super.key});

  @override
  State<RelicsManagementScreen> createState() => _RelicsManagementScreenState();
}

// 2. CREATED THE STATE CLASS
class _RelicsManagementScreenState extends State<RelicsManagementScreen> {

  // 3. SET IMMERSIVE STICKY MODE ON INIT
  @override
  void initState() {
    super.initState();
    // Sets the app to full screen. System bars appear temporarily on a swipe
    // from the edge and then disappear for a second.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  // 4. REVERT UI MODE ON DISPOSE
  @override
  void dispose() {
    // Revert to a standard full-screen mode when this screen is popped/removed.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Relics Management'),
        backgroundColor: Colors.brown[500],
        foregroundColor: Colors.white,
      ),
      body: Container(
        color: Colors.white,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _managementCard(
                  context,
                  icon: Icons.add_circle_outline,
                  label: 'Add New Relics',
                  description: 'Upload and add new relics to the museum collection',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddRelicsScreen()),
                  ),
                ),
                const SizedBox(height: 30),
                _managementCard(
                  context,
                  icon: Icons.visibility,
                  label: 'View & Edit Relics',
                  description: 'View all relics and edit their information',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ViewAddedRelicsScreen()),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Helper method moved to the State class
  Widget _managementCard(
      BuildContext context, {
        required IconData icon,
        required String label,
        required String description,
        required VoidCallback onTap,
      }) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      elevation: 5,
      color: Colors.brown[400],
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: 350,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(icon, size: 50, color: Colors.white),
              const SizedBox(height: 16),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}