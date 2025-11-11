import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NearbyDoctorsMapScreen extends StatefulWidget {
  const NearbyDoctorsMapScreen({super.key});

  @override
  State<NearbyDoctorsMapScreen> createState() => _NearbyDoctorsMapScreenState();
}

class _NearbyDoctorsMapScreenState extends State<NearbyDoctorsMapScreen> {
  final searchController = TextEditingController();
  String searchQuery = '';

  LatLng center = const LatLng(-0.3031, 36.0800); // Nakuru default center

  Stream<QuerySnapshot> getDoctorsStream() {
    final baseQuery = FirebaseFirestore.instance
        .collection('doctors')
        .where('isAvailable', isEqualTo: true);

    if (searchQuery.isNotEmpty) {
      return baseQuery
          .where('specialization', isGreaterThanOrEqualTo: searchQuery)
          .where('specialization', isLessThanOrEqualTo: '$searchQuery\uf8ff')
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pushReplacementNamed(context, '/patientDashboard');
          },
        ),
        title: const Text('Find a Doctor'),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF101c22) : const Color(0xFFF6F7F8),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              onChanged: (val) => setState(() => searchQuery = val.trim()),
              decoration: InputDecoration(
                hintText: 'Search for a doctor or clinic',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: isDark ? const Color(0xFF1a2a33) : Colors.grey[200],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),

          // Map
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: getDoctorsStream(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs;

                final markers = docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final doctorId = doc.id;
                  final lat = data['clinicLocation']?['lat'] ?? center.latitude;
                  final lng = data['clinicLocation']?['lng'] ?? center.longitude;

                  return Marker(
                    point: LatLng(lat, lng),
                    width: 32.0,
                    height: 32.0,
                    child: GestureDetector(
                      onTap: () => _goToDoctorProfile(doctorId),
                      child: const Icon(Icons.location_on, color: Color(0xFF13a4ec), size: 32),
                    ),
                  );
                }).toList();

                return FlutterMap(
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 13,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.patadaktari.patadaktari',
                    ),
                    MarkerLayer(markers: markers),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
