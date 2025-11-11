import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditDoctorProfileScreen extends StatefulWidget {
  const EditDoctorProfileScreen({super.key});

  @override
  State<EditDoctorProfileScreen> createState() => _EditDoctorProfileScreenState();
}

class _EditDoctorProfileScreenState extends State<EditDoctorProfileScreen> {
  final clinicNameController = TextEditingController();
  LatLng clinicLocation = const LatLng(-0.3031, 36.0800); // Default Nakuru
  bool isLoading = true;

  // 1. New state variables to hold fetched data
  String fullName = '';
  String specialization = '';
  String email = '';

  @override
  void initState() {
    super.initState();
    _loadDoctorProfile();
  }

  Future<void> _loadDoctorProfile() async {
    final doctorId = FirebaseAuth.instance.currentUser?.uid;
    // Get the email from Firebase Auth if the user is logged in
    final userEmail = FirebaseAuth.instance.currentUser?.email ?? '';

    if (doctorId == null) return;

    final doc = await FirebaseFirestore.instance.collection('doctors').doc(doctorId).get();
    final data = doc.data();
    if (data != null) {
      setState(() {
        fullName = data['fullName'] ?? 'N/A';
        specialization = data['specialization'] ?? 'N/A';
        email = userEmail.isNotEmpty ? userEmail : (data['email'] ?? 'N/A'); // Prefer Auth email, fallback to Firestore/N/A

        clinicNameController.text = data['clinicName'] ?? '';
        final location = data['location'];
        if (location != null && location is Map && location['lat'] != null && location['lng'] != null) {
          clinicLocation = LatLng(location['lat'] as double, location['lng'] as double);
        }
        isLoading = false;
      });
    } else {
      // If document doesn't exist, stop loading and potentially set a default email from Auth
      setState(() {
        email = userEmail.isNotEmpty ? userEmail : 'N/A';
        isLoading = false;
      });
    }
  }

  void _updateLocation() {
    // Simulated new location — replace with picker or geolocation logic
    setState(() {
      clinicLocation = const LatLng(-0.295, 36.075);
    });
  }

  Future<void> _submitProfileUpdate() async {
    final doctorId = FirebaseAuth.instance.currentUser?.uid;
    if (doctorId == null) return;

    final clinicName = clinicNameController.text.trim();

    try {
      await FirebaseFirestore.instance.collection('doctors').doc(doctorId).update({
        'clinicName': clinicName,
        'location': {
          'lat': clinicLocation.latitude,
          'lng': clinicLocation.longitude,
        },
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating profile: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF101c22) : const Color(0xFFF6F7F8),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 3. Use the state variables instead of hardcoded strings
            _readOnlyField('Full Name', fullName, isDark),
            const SizedBox(height: 16),
            _readOnlyField('Specialization', specialization, isDark),
            const SizedBox(height: 16),
            _readOnlyField('Email', email, isDark),
            const SizedBox(height: 16),

            const Text('Clinic Name', style: TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 6),
            TextField(
              controller: clinicNameController,
              decoration: InputDecoration(
                hintText: 'Enter clinic name',
                filled: true,
                fillColor: isDark ? const Color(0xFF1e293b) : Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 24),

            // Map Location
            const Text('Clinic Location', style: TextStyle(fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 200,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: clinicLocation,
                    initialZoom: 15,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.patadaktari.patadaktari',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: clinicLocation,
                          child: const Icon(Icons.location_on, color: Color(0xFF13a4ec), size: 32),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: ElevatedButton.icon(
                onPressed: _updateLocation,
                icon: const Icon(Icons.edit_location_alt),
                label: const Text('Update Location'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark ? Colors.black54 : Colors.white70,
                  foregroundColor: isDark ? Colors.white : Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
              ),
            ),
          ],
        ),
      ),

      // Update Button
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF101c22) : Colors.white,
          border: Border(top: BorderSide(color: isDark ? Colors.grey[800]! : Colors.grey[300]!)),
        ),
        child: ElevatedButton(
          onPressed: _submitProfileUpdate,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF13a4ec),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text('Update Profile', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _readOnlyField(String label, String value, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1e293b) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? Colors.grey[700]! : Colors.grey[300]!),
          ),
          child: Text(value, style: const TextStyle(fontSize: 16)),
        ),
      ],
    );
  }
}