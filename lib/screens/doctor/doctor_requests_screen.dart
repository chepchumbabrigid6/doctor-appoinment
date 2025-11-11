import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DoctorRequestsScreen extends StatelessWidget {
  const DoctorRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final doctorId = FirebaseAuth.instance.currentUser?.uid;

    final requestsQuery = FirebaseFirestore.instance
        .collection('appointmentRequests')
        .where('doctorId', isEqualTo: doctorId)
        .where('status', isEqualTo: 'pending')
        .orderBy('requestedAt', descending: true);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Requests'),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF101c22) : const Color(0xFFF6F7F8),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: requestsQuery.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(
              child: Text('No new appointment requests', style: TextStyle(fontSize: 16)),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final requestId = docs[index].id;
              final patientName = data['patientName'] ?? 'Unknown';
              final doctorName = data['doctorName'] ?? '';
              final imageUrl = data['patientImage'] ?? '';
              final requestedAt = (data['requestedAt'] as Timestamp?)?.toDate();
              final formattedTime = requestedAt != null
                  ? '${requestedAt.day}/${requestedAt.month}/${requestedAt.year} • ${requestedAt.hour.toString().padLeft(2, '0')}:${requestedAt.minute.toString().padLeft(2, '0')}'
                  : '—';

              return _RequestCard(
                patientName: patientName,
                doctorName: doctorName,
                imageUrl: imageUrl,
                requestedAt: formattedTime,
                onAccept: () => _handleAccept(context, requestId, data),
                onDecline: () => _handleDecline(context, requestId, data),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _handleAccept(BuildContext context, String requestId, Map<String, dynamic> requestData) async {
    final startTime = requestData['startTime'] as Timestamp?;
    final duration = requestData['duration'] ?? 30;

    if (startTime != null) {
      try {
        await FirebaseFirestore.instance
            .collection('appointmentRequests')
            .doc(requestId)
            .update({'status': 'accepted'});

        await FirebaseFirestore.instance.collection('appointments').add({
          'doctorId': requestData['doctorId'],
          'patientId': requestData['patientId'],
          'doctorName': requestData['doctorName'],
          'patientName': requestData['patientName'],
          'patientImage': requestData['patientImage'],
          'startTime': startTime,
          'time': requestData['time'],
          'date': requestData['date'],
          'duration': duration,
          'status': 'accepted',
          'attended': false,
          'createdAt': Timestamp.now(),
        });

        await FirebaseFirestore.instance.collection('notifications').add({
          'patientId': requestData['patientId'],
          'doctorId': requestData['doctorId'],
          'doctorName': requestData['doctorName'],
          'appointmentId': requestId,
          'status': 'accepted',
          'message': 'Your appointment was accepted by Dr. ${requestData['doctorName']}',
          'timestamp': FieldValue.serverTimestamp(),
          'read': false,
        });
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error accepting request: $e')),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Missing start time. Cannot confirm appointment.')),
      );
    }
  }

  Future<void> _handleDecline(BuildContext context, String requestId, Map<String, dynamic> requestData) async {
    try {
      await FirebaseFirestore.instance
          .collection('appointmentRequests')
          .doc(requestId)
          .update({'status': 'declined'});

      await FirebaseFirestore.instance.collection('notifications').add({
        'patientId': requestData['patientId'],
        'doctorId': requestData['doctorId'],
        'doctorName': requestData['doctorName'],
        'appointmentId': requestId,
        'status': 'declined',
        'message': 'Your appointment was declined by Dr. ${requestData['doctorName']}',
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
      });
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error declining request: $e')),
        );
      }
    }
  }
}

class _RequestCard extends StatelessWidget {
  final String patientName;
  final String doctorName;
  final String imageUrl;
  final String requestedAt;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _RequestCard({
    required this.patientName,
    required this.doctorName,
    required this.imageUrl,
    required this.requestedAt,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1e293b) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Patient: $patientName',
                          style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600])),
                      const SizedBox(height: 4),
                      const Text('New Appointment Request',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text('Requested: $requestedAt',
                          style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600])),
                    ],
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: imageUrl.isNotEmpty
                      ? Image.network(imageUrl, width: 80, height: 80, fit: BoxFit.cover)
                      : Container(
                    width: 80,
                    height: 80,
                    color: Colors.blue[200],
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: onAccept,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF13a4ec),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('Accept', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onDecline,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      foregroundColor: isDark ? Colors.white : Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('Decline', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
