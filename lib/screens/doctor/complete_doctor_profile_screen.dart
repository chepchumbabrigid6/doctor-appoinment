// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CompleteDoctorProfileScreen extends StatefulWidget {
  const CompleteDoctorProfileScreen({super.key});

  @override
  State<CompleteDoctorProfileScreen> createState() => _CompleteDoctorProfileScreenState();
}

class _CompleteDoctorProfileScreenState extends State<CompleteDoctorProfileScreen> {
  final clinicNameController = TextEditingController();
  final locationNameController = TextEditingController();
  LatLng? selectedLocation;

  final doctorId = FirebaseAuth.instance.currentUser?.uid;
  String _fullName = 'Loading...';
  String _specialization = 'Loading...';

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    if (doctorId == null) {
      if (mounted) {
        setState(() {
          _fullName = 'Error: No User ID';
          _specialization = 'Error: No User ID';
        });
      }
      return;
    }

    try {
      final docRef = FirebaseFirestore.instance.collection('doctors').doc(doctorId);
      final docSnapshot = await docRef.get();

      if (docSnapshot.exists) {
        final data = docSnapshot.data() as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _fullName = data['fullName'] ?? 'Name Not Found';
            _specialization = data['specialization'] ?? 'Specialization Not Found';
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _fullName = FirebaseAuth.instance.currentUser?.displayName ?? 'Profile Missing';
            _specialization = 'Not Set';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _fullName = 'Load Error';
          _specialization = 'Load Error';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load profile details: $e')),
        );
      }
    }
  }

  Future<void> _saveProfile() async {
    if (clinicNameController.text.trim().isEmpty ||
        locationNameController.text.trim().isEmpty ||
        selectedLocation == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter all fields and select location')),
      );
      return;
    }

    await FirebaseFirestore.instance.collection('doctors').doc(doctorId).set({
      'fullName': _fullName,
      'specialization': _specialization,
      'clinicName': clinicNameController.text.trim(),
      'locationName': locationNameController.text.trim(),
      'clinicLocation': {
        'lat': selectedLocation!.latitude,
        'lng': selectedLocation!.longitude,
      },
      'isProfileComplete': true,
    }, SetOptions(merge: true));

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/doctorDashboard');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1e293b) : const Color(0xFFE5E7EB);
    final fieldColor = isDark ? const Color(0xFF101c22) : const Color(0xFFF6F7F8);
    final primaryColor = const Color(0xFF13a4ec);
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Profile'),
        centerTitle: true,
        backgroundColor: fieldColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Full Name
            TextField(
              readOnly: true,
              controller: TextEditingController(text: _fullName),
              decoration: InputDecoration(
                labelText: 'Full Name',
                filled: true,
                fillColor: cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
              ),
              style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),

            // Specialization
            TextField(
              readOnly: true,
              controller: TextEditingController(text: _specialization),
              decoration: InputDecoration(
                labelText: 'Specialization',
                filled: true,
                fillColor: cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
              ),
              style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),

            // Clinic Name
            TextField(
              controller: clinicNameController,
              decoration: InputDecoration(
                labelText: 'Clinic Name',
                filled: true,
                fillColor: fieldColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primaryColor)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primaryColor, width: 2)),
                labelStyle: TextStyle(color: primaryColor),
              ),
              style: TextStyle(color: textColor),
            ),
            const SizedBox(height: 16),

            // Location Name
            TextField(
              controller: locationNameController,
              decoration: InputDecoration(
                labelText: 'Location Name',
                filled: true,
                fillColor: fieldColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primaryColor)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primaryColor, width: 2)),
                labelStyle: TextStyle(color: primaryColor),
              ),
              style: TextStyle(color: textColor),
            ),
            const SizedBox(height: 24),

            // Map Picker
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Clinic Location (Tap on map to select)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: textColor),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 250,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 5, offset: const Offset(0, 2))],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: const LatLng(-0.3031, 36.0800),
                        initialZoom: 13,
                        onTap: (tapPosition, latLng) {
                          setState(() => selectedLocation = latLng);
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.patadaktari.patadaktari',
                        ),
                        if (selectedLocation != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: selectedLocation!,
                                width: 40,
                                height: 40,
                                child: Icon(Icons.location_pin, color: Colors.red[700], size: 40),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                if (selectedLocation != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'Selected Coordinates: ${selectedLocation!.latitude.toStringAsFixed(5)}, ${selectedLocation!.longitude.toStringAsFixed(5)}',
                      style: TextStyle(color: primaryColor, fontWeight: FontWeight.w500),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: ElevatedButton(
          onPressed: _saveProfile,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            foregroundColor: Colors.white,
          ),
          child: const Text('Save & Continue', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        ),
      ),
    );
  }
}