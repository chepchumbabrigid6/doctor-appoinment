import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:patadaktari/notification_service.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  final searchController = TextEditingController();
  final patientId = FirebaseAuth.instance.currentUser?.uid;
  String searchQuery = '';
  StreamSubscription? _notificationSub;

  @override
  void initState() {
    super.initState();

    if (patientId != null) {
      _notificationSub = FirebaseFirestore.instance
          .collection('notifications')
          .where('patientId', isEqualTo: patientId)
          .where('read', isEqualTo: false)
          .snapshots()
          .listen((snapshot) {
        for (var doc in snapshot.docs) {
          final data = doc.data();
          final message = data['message'] ?? 'You have a new notification';

          NotificationService.showNotification(
            'Appointment Update',
            message,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _notificationSub?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot> getDoctorsStream() {
    final baseQuery = FirebaseFirestore.instance
        .collection('doctors')
        .where('isAvailable', isEqualTo: true);

    if (searchQuery.isNotEmpty) {
      return baseQuery
          .where('specialization', isGreaterThanOrEqualTo: searchQuery)
          .where('specialization', isLessThanOrEqualTo: '$searchQuery\uf8ff')
          .orderBy('specialization')
          .snapshots();
    }

    return baseQuery.snapshots();
  }

  void _goToDoctorProfile(String doctorId) {
    Navigator.pushNamed(context, '/patientDoctorProfile', arguments: doctorId);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Home'),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF101c22) : const Color(0xFFF6F7F8),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              Navigator.pushNamed(context, '/patientNotifications');
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Search Bar
            TextField(
              controller: searchController,
              onChanged: (val) => setState(() => searchQuery = val.trim()),
              decoration: InputDecoration(
                hintText: 'Search for doctors',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: isDark ? const Color(0xFF1a2a33) : Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 24),

            // Recommended Doctors
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Recommended Doctors',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: getDoctorsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data?.docs ?? [];

                  if (docs.isEmpty) {
                    return const Center(child: Text('No doctors found'));
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data = docs[index].data() as Map<String, dynamic>;
                      final doctorId = docs[index].id;
                      final name = data['fullName'] ?? 'Unknown';
                      final specialization = data['specialization'] ?? 'General';
                      final locationName = data['locationName'] ?? 'Location not set';

                      return InkWell(
                        onTap: () => _goToDoctorProfile(doctorId),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1e293b) : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: isDark ? Colors.blue[800] : Colors.blue[100],
                                child: const Icon(
                                  Icons.person,
                                  size: 30,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    Text(specialization,
                                        style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600])),
                                    Text(locationName,
                                        style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600])),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios, size: 16),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
