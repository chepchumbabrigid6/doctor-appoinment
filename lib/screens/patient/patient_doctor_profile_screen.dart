import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:patadaktari/widgets/weekly_availability_viewer.dart';

class PatientDoctorProfileScreen extends StatelessWidget {
  final String doctorId;

  const PatientDoctorProfileScreen({super.key, required this.doctorId});

  Future<DocumentSnapshot> _getDoctorProfile() {
    return FirebaseFirestore.instance.collection('doctors').doc(doctorId).get();
  }

  // Helper method for error/loading fallback
  Map<String, Map<String, String>> _getEmptyAvailabilitySchedule() {
    return {
      'Monday': {'startTime': '', 'endTime': ''},
      'Tuesday': {'startTime': '', 'endTime': ''},
      'Wednesday': {'startTime': '', 'endTime': ''},
      'Thursday': {'startTime': '', 'endTime': ''},
      'Friday': {'startTime': '', 'endTime': ''},
      'Saturday': {'startTime': '', 'endTime': ''},
      'Sunday': {'startTime': '', 'endTime': ''},
    };
  }

  // CORRECTED: Fetches availability and merges it with a 7-day default schedule
  Future<Map<String, Map<String, String>>> _getWeeklyAvailability() async {
    // Define a complete 7-day default schedule with empty strings
    final Map<String, Map<String, String>> defaultSchedule = _getEmptyAvailabilitySchedule();

    try {
      final availabilityDoc = await FirebaseFirestore.instance
          .collection('availability')
          .doc(doctorId)
          .get();

      // If the document doesn't exist, return the full default schedule (all closed)
      if (!availabilityDoc.exists) {
        return defaultSchedule;
      }

      final data = availabilityDoc.data();
      // Safely cast the fetched weeklySchedule data
      final weeklyScheduleFromFirestore = data?['weeklySchedule'] as Map<String, dynamic>? ?? {};

      // Start with the default schedule
      final Map<String, Map<String, String>> finalSchedule = Map.from(defaultSchedule);

      // Iterate over the fetched data and merge/overwrite the default schedule
      weeklyScheduleFromFirestore.forEach((day, value) {
        // Only merge if the day key is valid and the value is a map
        if (finalSchedule.containsKey(day) && value is Map<String, dynamic>) {
          finalSchedule[day] = {
            'startTime': value['start']?.toString() ?? '',
            'endTime': value['end']?.toString() ?? '',
          };
        }
      });

      // 4. Return the full 7-day schedule (merged)
      return finalSchedule;
    } catch (e) {
      // Log error for debugging but return a default empty schedule gracefully
      return defaultSchedule;
    }
  }

  void _startBooking(BuildContext context) {
    Navigator.pushNamed(context, '/appointmentBooking', arguments: doctorId);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Doctor Profile'),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF101c22) : const Color(0xFFF6F7F8),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: _getDoctorProfile(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final data = snapshot.data?.data() as Map<String, dynamic>?;

          if (data == null) {
            return const Center(child: Text('Doctor not found'));
          }

          final name = data['fullName'] ?? 'Unknown';
          final specialization = data['specialization'] ?? 'General';
          final phone = data['phone'] ?? 'N/A';
          final email = data['email'] ?? 'N/A';
          // final isAvailable = data['isAvailable'] ?? false; // No longer needed for UI

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                child: Column(
                  children: [
                    // Profile Section
                    Column(
                      children: [
                        CircleAvatar(
                          radius: 64,
                          backgroundColor: isDark ? Colors.blue[800] : Colors.blue[100],
                          child: const Icon(Icons.person, size: 60, color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        Text(name,
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.bold)),
                        Text(specialization,
                            style: const TextStyle(color: Color(0xFF13a4ec))),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // 🕒 Weekly Availability Section
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Weekly Availability',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        FutureBuilder<Map<String, Map<String, String>>>(
                          future: _getWeeklyAvailability(),
                          builder: (context, availabilitySnapshot) {
                            if (availabilitySnapshot.connectionState ==
                                ConnectionState.waiting) {
                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF1e293b)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: const [
                                    BoxShadow(color: Colors.black12, blurRadius: 4)
                                  ],
                                ),
                                child: const Center(
                                    child: LinearProgressIndicator()),
                              );
                            }

                            if (availabilitySnapshot.hasError || availabilitySnapshot.data == null) {
                              // On error, display the viewer with an empty schedule
                              return WeeklyAvailabilityViewer(schedule: _getEmptyAvailabilitySchedule());
                            }

                            final availability = availabilitySnapshot.data!;

                            // The viewer now receives a full 7-day schedule,
                            // displaying "Closed" for empty days.
                            return WeeklyAvailabilityViewer(schedule: availability);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),


                    // Contact Info Section
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Contact Information',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1e293b)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [
                              BoxShadow(color: Colors.black12, blurRadius: 4)
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Phone',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w500)),
                                  Text(phone),
                                ],
                              ),
                              const Divider(),
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Email',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w500)),
                                  Flexible(
                                    child: Text(
                                      email,
                                      textAlign: TextAlign.right,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),

              // Book Appointment Button
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF101c22)
                        : Colors.white,
                    border: Border(
                        top: BorderSide(
                            color: isDark
                                ? Colors.grey[800]!
                                : Colors.grey[300]!)),
                  ),
                  child: ElevatedButton(
                    onPressed: () => _startBooking(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF13a4ec),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(
                      'Book Appointment',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
