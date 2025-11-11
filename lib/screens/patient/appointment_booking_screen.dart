// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AppointmentBookingScreen extends StatefulWidget {
  final String doctorId;

  const AppointmentBookingScreen({super.key, required this.doctorId});

  @override
  State<AppointmentBookingScreen> createState() => _AppointmentBookingScreenState();
}

class _AppointmentBookingScreenState extends State<AppointmentBookingScreen> {
  DateTime selectedDate = DateTime.now();
  String selectedTime = '10:00 AM';
  Map<String, dynamic>? doctorSchedule;

  @override
  void initState() {
    super.initState();
    _fetchDoctorAvailability();
  }

  Future<void> _fetchDoctorAvailability() async {
    final docRef = FirebaseFirestore.instance
        .collection('availability')
        .doc(widget.doctorId);

    final snapshot = await docRef.get();

    if (snapshot.exists) {
      setState(() {
        doctorSchedule = snapshot.data()?['weeklySchedule'];
      });
    }
  }

  Future<void> _showTimePicker() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF13a4ec),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        selectedTime = picked.format(context);
      });
    }
  }

  TimeOfDay _parseTime(String timeString) {
    try {
      final timeParts = timeString.split(RegExp(r'[: ]'));
      if (timeParts.length < 2) return TimeOfDay.now();

      int hour = int.parse(timeParts[0]);
      int minute = int.parse(timeParts[1]);
      if (timeParts.length > 2) {
        final period = timeParts[2].toUpperCase();
        if (period == 'PM' && hour != 12) hour += 12;
        if (period == 'AM' && hour == 12) hour = 0;
      }

      return TimeOfDay(hour: hour, minute: minute);
    } catch (_) {
      return TimeOfDay.now();
    }
  }

  bool _isDoctorAvailable(BuildContext context) {
    if (doctorSchedule == null || doctorSchedule!.isEmpty) return false;

    final weekday = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ][selectedDate.weekday - 1];

    final dayData = doctorSchedule![weekday];
    if (dayData == null) return false;

    final start = dayData['start'] ?? '';
    final end = dayData['end'] ?? '';
    if (start.isEmpty || end.isEmpty) return false;

    final selected = _parseTime(selectedTime);
    final startTime = _parseTime(start);
    final endTime = _parseTime(end);

    bool afterStart = (selected.hour > startTime.hour) ||
        (selected.hour == startTime.hour && selected.minute >= startTime.minute);

    bool beforeEnd = (selected.hour < endTime.hour) ||
        (selected.hour == endTime.hour && selected.minute <= endTime.minute);

    return afterStart && beforeEnd;
  }

  Future<void> _submitAppointment() async {
    final patientId = FirebaseAuth.instance.currentUser?.uid;
    if (patientId == null) return;

    if (!_isDoctorAvailable(context)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Doctor is not available at the selected time. Please choose another time."),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(patientId)
        .get();
    final userData = userDoc.data();

    final patientName = userData?['fullName'] ?? 'Unknown';
    final patientImage = userData?['profileImage'] ?? '';

    final doctorDoc = await FirebaseFirestore.instance
        .collection('doctors')
        .doc(widget.doctorId)
        .get();
    final doctorName = doctorDoc.data()?['fullName'] ?? 'Doctor';

    final timeOfDay = _parseTime(selectedTime);
    final startTime = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      timeOfDay.hour,
      timeOfDay.minute,
    );

    final appointmentData = {
      'doctorId': widget.doctorId,
      'doctorName': doctorName, // ✅ Added doctorName here
      'patientId': patientId,
      'patientName': patientName,
      'patientImage': patientImage,
      'date': Timestamp.fromDate(selectedDate),
      'time': selectedTime,
      'startTime': Timestamp.fromDate(startTime),
      'status': 'pending',
      'requestedAt': FieldValue.serverTimestamp(),
    };

    await FirebaseFirestore.instance
        .collection('appointmentRequests')
        .add(appointmentData);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Appointment request sent')),
    );

    Navigator.pushReplacementNamed(context, '/patientDashboard');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
        appBar: AppBar(
          title: const Text('Book Appointment'),
          centerTitle: true,
          backgroundColor: isDark ? const Color(0xFF101c22) : const Color(0xFFF6F7F8),
        ),
        body: doctorSchedule == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Date', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              CalendarDatePicker(
                initialDate: selectedDate,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 60)),
                onDateChanged: (date) => setState(() => selectedDate = date),
              ),
              const SizedBox(height: 24),
              const Text('Select Time', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Card(
                color: isDark ? const Color(0xFF1a2a33) : const Color(0xFFE7EFF3),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF101c22) : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF13a4ec), width: 2),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.access_time, color: Color(0xFF13a4ec)),
                            const SizedBox(width: 8),
                            Text(
                              selectedTime,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF13a4ec),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _showTimePicker,
                        icon: const Icon(Icons.schedule, size: 20),
                        label: const Text('Choose Time'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF13a4ec),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF101c22) : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDark ? Colors.grey[800]! : Colors.grey[300]!,
                ),
              ),
            ),
          child: ElevatedButton(
            onPressed: _submitAppointment,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF13a4ec),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text(
              'Finish Booking',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
    );
  }
}
