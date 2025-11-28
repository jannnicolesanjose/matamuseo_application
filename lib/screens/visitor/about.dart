import 'package:flutter/material.dart';
import 'package:matamuseo/shared/slogan_animate.dart';
import 'package:url_launcher/url_launcher.dart' show launchUrl;

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Logo/Image
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  'assets/lamatamuseo.png',
                  height: 150,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 24),

            const FancyAnimatedText(),
            const SizedBox(height: 34),

            // App Title
            const Text(
              textAlign: TextAlign.center,
              'MataMuseo: AI Museum Assistant',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.brown,
              ),
            ),
            const SizedBox(height: 16),

            // Description
            const Text(
              textAlign: TextAlign.justify,
              'Welcome to MataMuseo an AI-powered mobile application designed to enhance your museum experience. '
                  'Named after the Tagalog word for "eyes," MataMuseo invites you to view the Museo De La Salle through a new lens: '
                  'one that blends technology with storytelling. Simply point your device at a relic, and let the app reveal the histories hidden in plain sight. '
                  'With intelligent relic recognition, interactive maps, and all new audio guides, MataMuseo helps you see history more clearly, mula sa bagong mata.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),

            // About MataMuseo
            const Text(
              'About MataMuseo',
              style: TextStyle(
                color: Colors.brown,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              textAlign: TextAlign.justify,
              'MataMuseo is a mobile application developed using AI-based computer vision to detect and identify museum relics. '
                  'Once a relic is recognized, the app retrieves relevant historical context, detailed descriptions, '
                  'and curatorial insights from its internal database. It also integrates interactive floor maps for seamless navigation '
                  'and includes an audio guide system designed to improve accessibility and engagement. '
                  'The system operates entirely on-device, so there is no need to fiddle with websites, internet connectivity, '
                  'or privacy concerns. Simply install the app and explore the museum.',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),

            // Key Features (with Icons and Spacing)
            const Text(
              'Key Features',
              style: TextStyle(
                color: Colors.brown,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            // 1. Real-Time Artifact Recognition
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.camera_alt, size: 20, color: Colors.green),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Real-Time Artifact Recognition using Vision Transformer AI Models',
                    textAlign: TextAlign.justify,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12), // Vertical space

            // 2. Curated information
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.book, size: 20, color: Colors.blue),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Curated information straight from Museo’s Official Website',
                    textAlign: TextAlign.justify,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12), // Vertical space

            // 3. Interactive Museo Map
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.map, size: 20, color: Colors.orange),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Interactive Museo Map - 2D',
                    textAlign: TextAlign.justify,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12), // Vertical space

            // 4. Explore History
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.history, size: 20, color: Colors.brown),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Explore History: Access curated information and timelines from Museo\'s Official Website',
                    textAlign: TextAlign.justify,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12), // Vertical space

            // 5. Admin Dashboard
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.admin_panel_settings, size: 20, color: Colors.red),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Admin Dashboard for managing admin profiles and relics',
                    textAlign: TextAlign.justify,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Developer Info
            const Text(
              'Developed By Students, For The People',
              style: TextStyle(
                color: Colors.brown,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              textAlign: TextAlign.justify,
              'This app was developed by a team of passionate students as part of their thesis project to bring technology and culture together.',
            ),
            const SizedBox(height: 24),

            // Contact Section (with RichText for selective bolding and spacing)
            const Text(
              'Contact Us',
              style: TextStyle(
                color: Colors.brown,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            // MataMuseo Email - RichText
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 14, color: Colors.black),
                children: <TextSpan>[
                  TextSpan(
                    text: '📧MataMuseo Email: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: 'museodlsmail@gmail.com'),
                ],
              ),
            ),
            const SizedBox(height: 8), // Vertical space

            // Museo De La Salle Email - RichText (Shorter Label)
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 14, color: Colors.black),
                children: <TextSpan>[
                  TextSpan(
                    text: '📧Museo De La Salle: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: 'museodelasalle@dlsud.edu.ph'),
                ],
              ),
            ),
            const SizedBox(height: 8), // Vertical space

            // Direct Line/Telefax - RichText
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 14, color: Colors.black),
                children: <TextSpan>[
                  TextSpan(
                    text: '📞Museo De La Salle Direct Line/Telefax: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: '+46 481.1940'),
                ],
              ),
            ),
            const SizedBox(height: 8), // Vertical space

            // Manila Line - RichText
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 14, color: Colors.black),
                children: <TextSpan>[
                  TextSpan(
                    text: '📞Museo De La Salle Manila Line: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: '+2 8779.5180'),
                ],
              ),
            ),
            const SizedBox(height: 8), // Vertical space

            // Cavite Trunkline - RichText
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 14, color: Colors.black),
                children: <TextSpan>[
                  TextSpan(
                    text: '📞Museo De La Salle Cavite Trunkline: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: '+2 8779.5180'),
                ],
              ),
            ),

            const SizedBox(height: 8),
            InkWell(
              onTap: () => launchUrl(Uri.parse('https://maps.app.goo.gl/XjFoT5HV9z29Hrxz7')),
              child: const Text(
                '📍 Find Museo De La Salle Here',
                style: TextStyle(color: Colors.blue),
              ),
            ),
            const SizedBox(height: 24),

            // Version
            const Text(
              'Version 1.0.0',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}