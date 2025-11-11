// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PatientHistoryScreen extends StatelessWidget {
  const PatientHistoryScreen({super.key});

  Stream<QuerySnapshot> getHistoryStream() {
    final patientId = FirebaseAuth.instance.currentUser?.uid;
    if (patientId == null) {
      // Return an empty stream if no user is logged in
      return const Stream.empty();
    }
    return FirebaseFirestore.instance
        .collection('appointments')
        .where('patientId', isEqualTo: patientId)
        .orderBy('startTime', descending: true)
        .snapshots();
  }

  // New function to clear only non-attended history (to preserve doctor's records)
  Future<void> clearAllHistory(BuildContext context) async {
    final patientId = FirebaseAuth.instance.currentUser?.uid;
    if (patientId == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: No logged-in user found.')),
        );
      }
      return;
    }

    // Confirmation dialog before deletion
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Non-Attended History?'),
        content: const Text(
            'This action will permanently delete all upcoming, canceled, or pending appointments from your history. Attended appointments will be preserved for record keeping.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear History', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    // Store context in a local variable before async gap
    final scaffoldContext = context;

    if (confirm == true) {
      if (scaffoldContext.mounted) {
        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
          const SnackBar(content: Text('Clearing history...')),
        );
      }

      try {
        // CRITICAL: Filter only for documents where 'attended' is explicitly false
        final querySnapshot = await FirebaseFirestore.instance
            .collection('appointments')
            .where('patientId', isEqualTo: patientId)
            .where('attended', isEqualTo: false)
            .get();

        final batch = FirebaseFirestore.instance.batch();
        int deletedCount = 0;
        for (var doc in querySnapshot.docs) {
          batch.delete(doc.reference);
          deletedCount++;
        }

        await batch.commit();

        // Show success message
        if (scaffoldContext.mounted) {
          ScaffoldMessenger.of(scaffoldContext).showSnackBar(
            SnackBar(content: Text('$deletedCount non-attended appointments cleared successfully!')),
          );
        }
      } catch (e) {
        // Show error message
        if (scaffoldContext.mounted) {
          ScaffoldMessenger.of(scaffoldContext).showSnackBar(
            SnackBar(content: Text('Failed to clear history: $e')),
          );
        }
        // ignore: avoid_print
        print('Error clearing history: $e'); // Log for debugging
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pushReplacementNamed(context, '/patientDashboard');
          },
        ),
        title: const Text('History'),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF101c22) : const Color(0xFFF6F7F8),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: getHistoryStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(child: Text('No appointment history found'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final doctorName = data['doctorName'] ?? 'Unknown';
              final visitType = data['visitType'] ?? 'Consultation';
              final imageUrl = data['doctorImage'] ?? '';
              final isAttended = data['attended'] as bool? ?? false; // Check for attended status

              // Safe timestamp handling
              final startTime = data['startTime'];
              DateTime? time;
              String formattedDate = 'Date unavailable';
              String formattedTime = 'Time unavailable';

              if (startTime != null) {
                if (startTime is Timestamp) {
                  time = startTime.toDate();
                } else if (startTime is DateTime) {
                  time = startTime;
                }

                if (time != null) {
                  formattedDate = '${time.day}/${time.month}/${time.year}';
                  formattedTime = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                }
              }

              // Determine status text and color
              String statusText = isAttended ? 'Attended' : 'Pending/Booked';
              Color statusColor = isAttended ? Colors.green : Colors.orange;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1e293b) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                  border: Border.all(color: statusColor.withOpacity(0.5), width: 1),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: isDark ? Colors.blue[800] : Colors.blue[100],
                      backgroundImage: imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
                      child: imageUrl.isEmpty
                          ? Icon(Icons.person, color: isDark ? Colors.white : Colors.white, size: 28)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(visitType, style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(doctorName, style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600])),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(formattedDate,
                            style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[300] : Colors.grey[700])),
                        Text(formattedTime,
                            style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[500] : Colors.grey[500])),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: statusColor,
                            ),
                          ),
                        )
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      // FloatingActionButton for "Clear All"
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => clearAllHistory(context),
        label: const Text('Clear All'),
        icon: const Icon(Icons.delete_forever),
        backgroundColor: Colors.redAccent,
      ),
    );
  }
}