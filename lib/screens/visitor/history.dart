import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart' show launchUrl;
import 'package:flutter_tts/flutter_tts.dart'; // Import the TTS package

// --- New Widget for Full-Screen Image View (Unchanged) ---
class FullScreenImageScreen extends StatelessWidget {
  final String imageUrl;
  final String? title;
  const FullScreenImageScreen({super.key, required this.imageUrl, this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        centerTitle: true,
        title: title != null
            ? Text(
          title!,
          // MODIFICATION: Ensuring the title text is BOLD
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        )
            : null,
      ),
      body: Center(
        child: Hero(
          tag: imageUrl,
          child: Image.asset(
            imageUrl,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
// ----------------------------------------------

// Converted to StatefulWidget to manage TTS state
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final FlutterTts flutterTts = FlutterTts();
  // -1 means no event is currently being read/queued
  int _currentReadingIndex = -1;
  // true if TTS is currently speaking
  bool _isSpeaking = false;

  final events = [
    {
      'title': 'Museo Logo',
      'image': 'assets/logo-banner.png',
      'description': 'Inspired by a 1988 visit to the Joven Panlilio House, '
          'The Museo de La Salle logo is rich with symbolism, primarily featuring the elegant Bahay na Bato to represent its preservation of 19th-century Philippine culture and heritage. '
          'Key elements like the modern three-stem fleur-de-lis and the Lasallian Star symbolize its deep-rooted connection to its Lasallian founders and its commitment to safeguarding the Filipino identity. '
          'Encapsulated in a round shape, the logo proudly bears its motto, "Preserving Culture. Creating Possibilities," highlighting its role as a leading institution in cultural preservation and education.',
      'link-description': 'To learn more about the history of Museo, please visit their official website:',
      'link': 'https://www.dlsud.edu.ph/museodelasalle/'
    },
    {
      'title': 'Establishment of Museo',
      'image': 'assets/founder.jpg',
      'description': 'Inspired by a 1988 visit to the Joven Panlilio House, '
          'Museo De La Salle was established in 1998 through the vision of Brother Andrew Gonzalez, '
          'FSC, to preserve and promote Filipino heritage, culture, and nationalism.',
      'link-description': 'To learn more about the history of Museo, please visit their official website:',
      'link': 'https://www.dlsud.edu.ph/museodelasalle/'
    },
    {
      'title': 'From Ashes to Legacy',
      'image': 'assets/construction2.jpg',
      'description': 'The 1991 Mount Pinatubo eruption led to the dismantling of the Panlilio ancestral home, '
          'prompting Br. Andrew and Joey Panlilio to revive their vision for a La Salle museum. '
          'Despite challenges, their shared commitment turned adversity into an opportunity to preserve history and culture.',
      'link-description': 'To learn more about the history of Museo, please visit their official website:',
      'link': 'https://www.dlsud.edu.ph/museodelasalle/'
    },
    {
      'title': 'Crafting Museo\'s Legacy',
      'image': 'assets/construction.jpg',
      'description': 'Construction of Museo began in 1996 under the leadership of Br. Andrew, with support from donors and friends. '
          'Joey Panlilio’s vision as interior designer and project manager led to the creation of a grand, museum-standard "bahay na bato." '
          'The structure, three times larger than a traditional one, reflects meticulous craftsmanship, with contributions from renowned consultants '
          'and donors like Dr. Jaime Laya and Dr. Eleuterio Pascual.',
      'link-description': 'To learn more about the history of Museo, please visit their official website:',
      'link': 'https://www.dlsud.edu.ph/museodelasalle/'
    },
    {
      'title': 'Preserving Culture, Inspiring Learning',
      'image': 'assets/tour.jpg',
      'description': 'Museo de La Salle is a symbol of collaboration dedicated to preserving Philippine art, history, and culture. '
          'Open to the public through guided tours, it serves as both a research center and a showcase of 19th-century Philippine culture. '
          'Featuring intricate wood carvings, hand paintings, and historical furniture, the museum offers a deep dive into the rich heritage of Cavite and the Philippines.',
      'link-description': 'To learn more about the history of Museo, please visit their official website:',
      'link': 'https://www.dlsud.edu.ph/museodelasalle/'
    },
    {
      'title': 'A Landmark in Cultural Preservation',
      'image': 'assets/construction3.jpg',
      'description': 'Museo de La Salle embodies the vision of Br. Andrew: a place where people can learn about Cavite and Philippine culture. '
          'As a cultural and historical institution, it stands as a testament to the perseverance, generosity, and leadership that made this vision a reality. '
          'Explore the museum’s rich heritage, where history is preserved, and minds are inspired.',
      'link-description': 'To learn more about the history of Museo, please visit their official website:',
      'link': 'https://www.dlsud.edu.ph/museodelasalle/'
    },
  ];

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  // Dispose of the TTS engine when the widget is removed
  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  // Setup TTS listeners and properties
  Future _initTts() async {
    await flutterTts.setLanguage("en-US"); // Set desired language
    await flutterTts.setSpeechRate(0.5); // Adjust rate as needed
    await flutterTts.setVolume(1.0);
    await flutterTts.setPitch(1.0);

    // Listener for when speech completes
    flutterTts.setCompletionHandler(() {
      setState(() {
        _isSpeaking = false;
        _currentReadingIndex = -1; // Reset index on completion
      });
    });

    // Listener for when speech stops (e.g., manually stopped or interrupted)
    flutterTts.setCancelHandler(() {
      setState(() {
        _isSpeaking = false;
        // Keep _currentReadingIndex so we know which section was interrupted
      });
    });
  }

  void _launchLink(String url) async {
    // Stop TTS if it's playing when a link is launched
    await _stopTts();
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      // ignore: only_throw_errors
      throw 'Could not launch $url';
    }
  }

  // Function to speak the text for a given event index
  Future<void> _speakText(int index) async {
    // If we click the same button and it's currently paused, resume.
    if (_currentReadingIndex == index && !_isSpeaking) {
      final result = await flutterTts.speak(events[index]['description']!);
      if (result == 1) {
        setState(() => _isSpeaking = true);
      }
      return;
    }

    // If a different section is playing, stop it first
    if (_isSpeaking) {
      await flutterTts.stop(); // This will trigger setCancelHandler
    }

    // Start speaking the new text
    final text = events[index]['description']!;
    final result = await flutterTts.speak(text);
    if (result == 1) {
      setState(() {
        _currentReadingIndex = index;
        _isSpeaking = true;
      });
    }
  }

  // Function to pause speech
  Future<void> _pauseTts() async {
    final result = await flutterTts.pause();
    if (result == 1) {
      setState(() => _isSpeaking = false);
    }
  }

  // Function to stop speech and reset the index
  Future<void> _stopTts() async {
    await flutterTts.stop(); // This triggers the setCancelHandler
    setState(() {
      _currentReadingIndex = -1;
      _isSpeaking = false;
    });
  }

  // Function to handle the button press (Play/Pause/Stop)
  void _handleTtsButton(int index) {
    if (_currentReadingIndex == index) {
      // If it's the current section:
      if (_isSpeaking) {
        // Currently playing -> Pause
        _pauseTts();
      } else {
        // Paused/Stopped -> Resume/Play
        _speakText(index);
      }
    } else {
      // It's a new section -> Start playing
      _speakText(index);
    }
  }


  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final event = events[index];
        final imageUrl = event['image'];
        // Check if this card is the one currently speaking/paused
        final isCurrent = _currentReadingIndex == index;
        // Determine the icon: Play if not current or not speaking; Pause if current and speaking.
        final IconData icon = isCurrent && _isSpeaking ? Icons.pause_circle_filled : Icons.play_circle_filled;
        // Choose a color to highlight the currently speaking card
        final Color cardColor = isCurrent && _isSpeaking
            ? Theme.of(context).colorScheme.primary.withOpacity(0.05)
            : Colors.white;

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 4,
          // Use the cardColor
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title and TTS button section (Row for alignment)
                Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: Text(
                          event['title']!,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.brown,
                            // Ensure no overflow
                          ),
                          overflow: TextOverflow.clip,
                          softWrap: true,
                        ),
                      ),
                    ),
                    // TTS Button
                    IconButton(
                      icon: Icon(
                        icon,
                        size: 30,
                        color: Colors.brown,
                      ),
                      onPressed: () => _handleTtsButton(index),
                      tooltip: isCurrent && _isSpeaking ? 'Pause Reading' : 'Start Reading',
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                if (imageUrl != null) ...[
                  GestureDetector(
                    onTap: () {
                      // Stop TTS when opening the full-screen image
                      _stopTts();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FullScreenImageScreen(
                            imageUrl: imageUrl,
                            title: event['title'],
                          ),
                        ),
                      );
                    },
                    child: Hero(
                      tag: imageUrl,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8.0),
                        child: Image.asset(
                          imageUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: 200,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                Text(
                  event['description']!,
                  textAlign: TextAlign.justify,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),

                if (event.containsKey('link')) ...[
                  const SizedBox(height: 12),
                  Text(
                    event['link-description'] ?? 'Visit the official website for more information:',
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () => _launchLink(event['link']!),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.link,
                          size: 18,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        // Use Flexible/Expanded if the link text could be long, but for a short title, it's usually safe
                        Text(
                          'Visit Official Website',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}