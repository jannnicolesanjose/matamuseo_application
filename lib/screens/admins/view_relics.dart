import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // <--- NEW: Import for SystemChrome
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:matamuseo/screens/admins/edit_relics.dart';
// Import the new detail screen
import 'package:matamuseo/screens/admins/relic_detail_screen.dart';

// 1. CONVERTED TO STATEFULWIDGET
class ViewAddedRelicsScreen extends StatefulWidget {
  const ViewAddedRelicsScreen({super.key});

  @override
  State<ViewAddedRelicsScreen> createState() => _ViewAddedRelicsScreenState();
}

// 2. CREATED THE STATE CLASS
class _ViewAddedRelicsScreenState extends State<ViewAddedRelicsScreen> {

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
        title: const Text('Added Relics'),
        backgroundColor: Colors.brown[500],
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        // Listen to changes in the 'relics' collection
        stream: FirebaseFirestore.instance.collection('relics').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error loading relics.'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.brown));
          }

          final relics = snapshot.data!.docs;
          if (relics.isEmpty) {
            return const Center(child: Text('No relics found.'));
          }

          return ListView.builder(
            itemCount: relics.length,
            itemBuilder: (context, index) {
              final doc = relics[index];
              final data = doc.data() as Map<String, dynamic>;

              final name = data['name'] ?? 'Unnamed';
              final description = data['description'] ?? 'No description';

              final Timestamp? createdAtTimestamp = data['createdAt'] as Timestamp?;
              final Timestamp? updatedAtTimestamp = data['updatedAt'] as Timestamp?;

              final DateTime? createdAt = createdAtTimestamp?.toDate();
              final DateTime? updatedAt = updatedAtTimestamp?.toDate();

              final rawImages = data['images'];
              final imageUrls = (rawImages is List)
                  ? rawImages.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
                  : <String>[];

              final thumbnailImageUrl = imageUrls.isNotEmpty ? imageUrls[0] : null;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(10),
                  // ADD onTap HANDLER HERE to view the relic details
                  onTap: () async{
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RelicDetailScreen(
                          docId: doc.id,
                          name: name,
                          description: description,
                          imageUrls: imageUrls,
                          createdAt: createdAt,
                          updatedAt: updatedAt,
                        ),
                      ),
                    );
                  },
                  leading: SizedBox(
                    width: 60,
                    height: 60,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: thumbnailImageUrl != null
                          ? Image.network(
                        thumbnailImageUrl,
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        // Added loading/error builders for better user experience
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey[200],
                          child: const Icon(Icons.broken_image, size: 30, color: Colors.grey),
                        ),
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                                  : null,
                              color: Colors.brown,
                            ),
                          );
                        },
                      )
                          : Container(
                        color: Colors.brown[100],
                        child: const Icon(Icons.image_not_supported, size: 30, color: Colors.brown),
                      ),
                    ),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Moved the Edit action to the detail screen, but kept it here as a direct shortcut
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditRelicScreen(
                                docId: doc.id,
                                name: name,
                                description: description,
                                imageUrls: imageUrls,
                              ),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Relic'),
                              content: const Text('Are you sure you want to delete this relic?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(true),
                                  child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            await FirebaseFirestore.instance
                                .collection('relics')
                                .doc(doc.id)
                                .delete();
                          }
                        },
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