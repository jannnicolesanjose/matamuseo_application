import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // <--- NEW: Import for SystemChrome
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminLogsScreen extends StatefulWidget {
  final bool canDelete;

  const AdminLogsScreen({super.key, this.canDelete = true});

  @override
  State<AdminLogsScreen> createState() => _AdminLogsScreenState();
}

class _AdminLogsScreenState extends State<AdminLogsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _selectedFilter = 'all'; // all, success, failed
  bool _isSelectionMode = false;
  Set<String> _selectedLogIds = {};

  // 1. SET IMMERSIVE STICKY MODE ON INIT
  @override
  void initState() {
    super.initState();
    // Sets the app to full screen. System bars appear temporarily on a swipe
    // from the edge and then disappear for a second.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  // 2. REVERT UI MODE ON DISPOSE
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
        title: const Text('Admin Logs'),
        backgroundColor: Colors.brown[500],
        foregroundColor: Colors.white,
        actions: [
          if (widget.canDelete) ...[
            if (_isSelectionMode) ...[
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: _selectedLogIds.isNotEmpty ? _deleteSelectedLogs : null,
              ),
              IconButton(
                icon: const Icon(Icons.clear),
                onPressed: _clearSelection,
              ),
            ] else ...[
              IconButton(
                icon: const Icon(Icons.select_all),
                onPressed: _toggleSelectionMode,
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'clear_all') {
                    _clearAllLogs();
                  } else {
                    setState(() {
                      _selectedFilter = value;
                    });
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'all',
                    child: Text('All Logs'),
                  ),
                  const PopupMenuItem(
                    value: 'success',
                    child: Text('Successful Logins'),
                  ),
                  const PopupMenuItem(
                    value: 'failed',
                    child: Text('Failed Logins'),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'clear_all',
                    child: Text('Clear All Logs', style: TextStyle(color: Colors.red)),
                  ),
                ],
                child: const Icon(Icons.more_vert),
              ),
            ],
          ] else ...[
            // For admin role - only show filter options, no delete functionality
            PopupMenuButton<String>(
              onSelected: (value) {
                setState(() {
                  _selectedFilter = value;
                });
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'all',
                  child: Text('All Logs'),
                ),
                const PopupMenuItem(
                  value: 'success',
                  child: Text('Successful Logins'),
                ),
                const PopupMenuItem(
                  value: 'failed',
                  child: Text('Failed Logins'),
                ),
              ],
              child: const Icon(Icons.filter_list),
            ),
          ],
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getLogsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.assignment_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No login attempts found',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          // Filter documents in memory to avoid Firestore index issues
          final allDocs = snapshot.data!.docs;
          final filteredDocs = _selectedFilter == 'all'
              ? allDocs
              : allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final success = data['success'] ?? false;
            return _selectedFilter == 'success' ? success : !success;
          }).toList();

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filteredDocs.length,
            itemBuilder: (context, index) {
              final doc = filteredDocs[index];
              final data = doc.data() as Map<String, dynamic>;
              final docId = doc.id;

              return _buildLogCard(data, docId);
            },
          );
        },
      ),
    );
  }

  Stream<QuerySnapshot> _getLogsStream() {
    // For all filters, just order by timestamp, and filter success/failed in memory
    return _firestore
        .collection('admin_logs')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  Widget _buildLogCard(Map<String, dynamic> data, String docId) {
    final username = data['username'] ?? 'Unknown';
    final success = data['success'] ?? false;
    final timestamp = data['timestamp'] as Timestamp?;
    // final ipAddress = data['ipAddress'] ?? 'Unknown'; // REMOVED: IP Address
    final userAgent = data['userAgent'] ?? 'Unknown';
    final errorMessage = data['errorMessage'];

    final dateTime = timestamp?.toDate() ?? DateTime.now();
    final formattedDate = '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    final formattedTime = '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';

    final isSelected = _selectedLogIds.contains(docId);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      color: isSelected ? Colors.blue.shade50 : null,
      child: InkWell(
        onTap: (widget.canDelete && _isSelectionMode) ? () => _toggleLogSelection(docId) : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (widget.canDelete && _isSelectionMode) ...[
                    Checkbox(
                      value: isSelected,
                      onChanged: (value) => _toggleLogSelection(docId),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Icon(
                    success ? Icons.check_circle : Icons.cancel,
                    color: success ? Colors.green : Colors.red,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          username,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          success ? 'Successful Login' : 'Failed Login',
                          style: TextStyle(
                            fontSize: 14,
                            color: success ? Colors.green : Colors.red,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        formattedTime,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (!success && errorMessage != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade600, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          errorMessage,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // REMOVED: IP Address display section
              // const SizedBox(height: 8),
              // Row(
              //   children: [
              //     Icon(Icons.location_on, size: 14, color: Colors.grey.shade600),
              //     const SizedBox(width: 4),
              //     Text(
              //       'IP: $ipAddress',
              //       style: TextStyle(
              //         fontSize: 12,
              //         color: Colors.grey.shade600,
              //       ),
              //     ),
              //   ],
              // ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      _selectedLogIds.clear();
    });
  }

  void _toggleLogSelection(String docId) {
    setState(() {
      if (_selectedLogIds.contains(docId)) {
        _selectedLogIds.remove(docId);
      } else {
        _selectedLogIds.add(docId);
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedLogIds.clear();
      _isSelectionMode = false;
    });
  }

  Future<void> _deleteSelectedLogs() async {
    if (_selectedLogIds.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Selected Logs'),
        content: Text('Are you sure you want to delete ${_selectedLogIds.length} selected log(s)?'),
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

    if (confirmed == true) {
      try {
        for (String docId in _selectedLogIds) {
          await _firestore.collection('admin_logs').doc(docId).delete();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${_selectedLogIds.length} log(s) deleted successfully')),
        );

        setState(() {
          _selectedLogIds.clear();
          _isSelectionMode = false;
        });
      } catch (e) {
        print('Error deleting logs: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete logs')),
        );
      }
    }
  }

  Future<void> _clearAllLogs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Logs'),
        content: const Text('Are you sure you want to delete all admin logs? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear All', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        // Get all log documents
        final querySnapshot = await _firestore.collection('admin_logs').get();

        // Delete each document
        for (QueryDocumentSnapshot doc in querySnapshot.docs) {
          await doc.reference.delete();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All logs cleared successfully')),
        );
      } catch (e) {
        print('Error clearing all logs: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to clear logs')),
        );
      }
    }
  }
}