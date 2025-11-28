import 'package:flutter/material.dart';
import 'package:matamuseo/screens/admins/edit_relics.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';

class RelicDetailScreen extends StatefulWidget {
  final String docId;
  final String name;
  final String description;
  final List<String> imageUrls;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const RelicDetailScreen({
    super.key,
    required this.docId,
    required this.name,
    required this.description,
    required this.imageUrls,
    this.createdAt,
    this.updatedAt,
  });

  @override
  State<RelicDetailScreen> createState() => _RelicDetailScreenState();
}

class _RelicDetailScreenState extends State<RelicDetailScreen> {

  // Helper function to format the DateTime
  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return DateFormat('MMM d, yyyy at h:mm a').format(date);
  }

  // 2. Set immersive mode on initialization
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  // 3. Reset UI mode when the screen is disposed (user navigates away)
  @override
  void dispose() {
    // Revert to a normal display mode when exiting the screen
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // New helper widget for a styled metadata tile
  Widget _buildMetadataTile({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.name),
        backgroundColor: Colors.brown[500],
        foregroundColor: Colors.white,
        elevation: 4,

        // The edit IconButton has been removed from the 'actions' list
        actions: const [
          // This list is now empty or can be removed if no other actions are needed.
          // Keeping it as an empty list 'const []' is valid.
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Image Carousel ---
            if (widget.imageUrls.isNotEmpty) // Use widget.imageUrls
              Padding(
                // ... (rest of the Image Carousel code)
                padding: const EdgeInsets.only(top: 10.0, bottom: 20.0),
                child: CarouselSlider(
                  options: CarouselOptions(
                    height: 350.0,
                    autoPlay: true,
                    autoPlayInterval: const Duration(seconds: 4),
                    enlargeCenterPage: true,
                    viewportFraction: 0.9,
                    aspectRatio: 2.0,
                  ),
                  items: widget.imageUrls.map((url) { // Use widget.imageUrls
                    return Builder(
                      builder: (BuildContext context) {
                        return Container(
                          // ... (rest of the image container code)
                          width: MediaQuery.of(context).size.width,
                          margin: const EdgeInsets.symmetric(horizontal: 5.0),
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                spreadRadius: 2,
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.network(
                              url,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                color: Colors.grey[400],
                                alignment: Alignment.center,
                                child: const Icon(Icons.image_not_supported, size: 60, color: Colors.white),
                              ),
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Center(
                                  child: CircularProgressIndicator(
                                    value: loadingProgress.expectedTotalBytes != null
                                        ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                        : null,
                                    color: Colors.brown[700],
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      },
                    );
                  }).toList(),
                ),
              )
            else
              Container(
                height: 250,
                color: Colors.brown[200],
                alignment: Alignment.center,
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.photo_library_outlined, size: 50, color: Colors.brown),
                    SizedBox(height: 10),
                    Text(
                      'No images available',
                      style: TextStyle(
                        color: Colors.brown,
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

            // --- Relic Name ---
            Padding(
              padding: const EdgeInsets.fromLTRB(25, 20, 25, 5),
              child: Text(
                widget.name, // Use widget.name
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Colors.brown[800],
                ),
              ),
            ),

            // --- Relic Description Section ---
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.brown[50],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Description',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.brown,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.description, // Use widget.description
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // --- Divider ---
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.0),
              child: Divider(thickness: 1),
            ),

            // --- Metadata (Created/Updated At) ---
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 15, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildMetadataTile(
                    icon: Icons.access_time,
                    title: 'Created At',
                    value: _formatDate(widget.createdAt), // Use widget.createdAt
                    color: Colors.green,
                  ),
                  const SizedBox(height: 10),
                  _buildMetadataTile(
                    icon: Icons.update,
                    title: 'Last Updated At',
                    value: _formatDate(widget.updatedAt), // Use widget.updatedAt
                    color: Colors.blueGrey,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}