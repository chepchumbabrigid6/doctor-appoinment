// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DoctorPatientsScreen extends StatefulWidget {
  const DoctorPatientsScreen({super.key});

  @override
  State<DoctorPatientsScreen> createState() => _DoctorPatientsScreenState();
}

class _DoctorPatientsScreenState extends State<DoctorPatientsScreen> {
  final doctorId = FirebaseAuth.instance.currentUser?.uid;

  Future<List<Map<String, dynamic>>> _fetchAttendedPatients() async {
    if (doctorId == null) return [];

    final appointmentsSnapshot = await FirebaseFirestore.instance
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
    // Ensure the doctor only sees completed/attended appointments
        .where('attended', isEqualTo: true)
        .orderBy('startTime', descending: true)
        .get();

    final attendedPatients = appointmentsSnapshot.docs.map((doc) {
      final data = doc.data();
      final time = (data['startTime'] as Timestamp?)?.toDate();
      final formattedDate = time != null
          ? '${time.day}/${time.month}/${time.year}'
          : '—';
      final formattedTime = time != null
          ? '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'
          : '—';

      return {
        'name': data['patientName'] ?? 'Unknown',
        'patientId': data['patientId'] ?? '',
        'date': formattedDate,
        'time': formattedTime,
      };
    }).toList();

    return attendedPatients;
  }

  // Use a proper CircleAvatar or a general widget that looks like one
  Widget _buildPatientAvatar(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CircleAvatar(
      radius: 24,
      backgroundColor: isDark ? Colors.blue[800] : Colors.blue[200],
      child: const Icon(
        Icons.person,
        color: Colors.white,
        size: 24,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Attended Patients'),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF101c22) : const Color(0xFFF6F7F8),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _fetchAttendedPatients(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final patients = snapshot.data ?? [];

          if (patients.isEmpty) {
            return const Center(
              child: Text('No attended patients yet', style: TextStyle(fontSize: 16)),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: patients.length,
            itemBuilder: (context, index) {
              final patient = patients[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1e293b) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                ),
                child: Row(
                  children: [
                    _buildPatientAvatar(context),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            patient['name'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Date: ${patient['date']} • Time: ${patient['time']}',
                            style: TextStyle(
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}