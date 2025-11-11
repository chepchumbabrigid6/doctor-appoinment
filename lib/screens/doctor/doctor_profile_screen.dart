// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:patadaktari/screens/doctor/edit_doctor_profile_screen.dart';
import 'package:patadaktari/widgets/weekly_availability_editor.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  final emailController = TextEditingController();
  String selectedHours = '09:00 AM - 05:00 PM';

  // Profile info
  String doctorName = 'Loading...';
  String specialization = 'Loading...';
  String profileImageUrl = '';

  // Weekly availability with start–end times
  Map<String, Map<String, String>> weeklyAvailability = {
    'Monday': {'start': '', 'end': ''},
    'Tuesday': {'start': '', 'end': ''},
    'Wednesday': {'start': '', 'end': ''},
    'Thursday': {'start': '', 'end': ''},
    'Friday': {'start': '', 'end': ''},
    'Saturday': {'start': '', 'end': ''},
    'Sunday': {'start': '', 'end': ''},
  };

  final doctorId = FirebaseAuth.instance.currentUser?.uid;
  bool isLoading = true;
  bool isAvailabilityLoading = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  // Load profile data
  Future<void> _loadProfile() async {
    if (doctorId == null) {
      if (mounted) {
        setState(() {
          doctorName = 'User Not Logged In';
          specialization = 'N/A';
          isLoading = false;
        });
      }
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('doctors')
          .doc(doctorId)
          .get();

      final data = doc.data();

      if (data != null && mounted) {
        setState(() {
          emailController.text = data['email'] ?? '';
          selectedHours = data['workingHours'] ?? selectedHours;
          doctorName = data['fullName'] ?? 'Dr. Unknown';
          specialization = data['specialization'] ?? 'Specialist';
          profileImageUrl = data['photoUrl'] ?? '';
          isLoading = false;
        });

        _loadAvailability();
      } else {
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        _showSnackBar('Error loading profile data: $e');
      }
    }
  }

  // Load weekly availability with proper type conversion
  Future<void> _loadAvailability() async {
    if (doctorId == null) return;

    try {
      if (mounted) {
        setState(() => isAvailabilityLoading = true);
      }

      final availabilityDoc = await FirebaseFirestore.instance
          .collection('availability')
          .doc(doctorId)
          .get();

      if (availabilityDoc.exists && mounted) {
        final data = availabilityDoc.data();
        final weeklySchedule = data?['weeklySchedule'] ?? {};

        // Maintain day order
        final orderedDays = [
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday',
          'Sunday'
        ];

        // Convert all values to String to fix type mismatch
        final orderedSchedule = {
          for (var day in orderedDays)
            day: {
              'start': (weeklySchedule[day]?['start'] ?? '').toString(),
              'end': (weeklySchedule[day]?['end'] ?? '').toString(),
            }
        };

        if (mounted) {
          setState(() => weeklyAvailability = orderedSchedule);
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error loading availability: $e');
      }
    } finally {
      if (mounted) setState(() => isAvailabilityLoading = false);
    }
  }

  // Save weekly availability
  Future<void> _saveAvailability(
      Map<String, Map<String, String>> updatedSchedule) async {
    if (doctorId == null) return;

    try {
      if (mounted) {
        setState(() => isAvailabilityLoading = true);
      }

      await FirebaseFirestore.instance
          .collection('availability')
          .doc(doctorId)
          .set({
        'weeklySchedule': updatedSchedule,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        setState(() => weeklyAvailability = updatedSchedule);
        _showSnackBar('Availability updated successfully!');
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error updating availability: $e');
      }
    } finally {
      if (mounted) setState(() => isAvailabilityLoading = false);
    }
  }

  // Save general profile info
  Future<void> _saveChanges() async {
    try {
      if (doctorId == null) {
        _showSnackBar('Error: User ID not found');
        return;
      }

      await FirebaseFirestore.instance.collection('doctors').doc(doctorId).update({
        'email': emailController.text.trim(),
        'workingHours': selectedHours,
        'fullName': doctorName,
        'specialization': specialization,
      });

      if (mounted) {
        _showSnackBar('Profile updated successfully!');
      }
    } catch (e) {
      _showSnackBar('Error updating profile: $e');
    }
  }

  // Helper method to show snackbar safely
  void _showSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  // Logout Confirmation Dialog
  Future<void> _showLogoutConfirmation() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1e293b) : Colors.white,
          title: Text(
            'Confirm Logout',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          content: Text(
            'Are you sure you want to logout?',
            style: TextStyle(
              color: isDark ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                _logout();
              },
              child: const Text(
                'Logout',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  // Delete Account Confirmation Dialog
  Future<void> _showDeleteAccountConfirmation() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1e293b) : Colors.white,
          title: Text(
            'Delete Account',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          content: Text(
            'This action cannot be undone. All your data will be permanently deleted. Are you sure you want to proceed?',
            style: TextStyle(
              color: isDark ? Colors.grey[300] : Colors.grey[700],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                _deleteAccount();
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/login');
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Error during logout: $e');
    }
  }

  Future<void> _deleteAccount() async {
    try {
      if (doctorId == null) return;

      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Text('Deleting account...'),
              ],
            ),
          );
        },
      );

      // Delete user data from Firestore
      await FirebaseFirestore.instance.collection('availability').doc(doctorId).delete();
      await FirebaseFirestore.instance.collection('doctors').doc(doctorId).delete();

      // Delete user from Firebase Auth
      await FirebaseAuth.instance.currentUser?.delete();

      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context).pop();

      // Navigate to signup screen
      Navigator.pushReplacementNamed(context, '/signup');

    } catch (e) {
      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context).pop();

      _showSnackBar(
        'Error deleting account: $e. You might need to re-login to delete.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Profile'),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF101c22) : const Color(0xFFF6F7F8),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Image + Info
            Column(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 64,
                      backgroundColor:
                      isDark ? Colors.blue[800] : Colors.blue[100],
                      child: profileImageUrl.isNotEmpty
                          ? ClipOval(
                        child: Image.network(
                          profileImageUrl,
                          width: 128,
                          height: 128,
                          fit: BoxFit.cover,
                        ),
                      )
                          : Icon(
                        Icons.person,
                        size: 80,
                        color:
                        isDark ? Colors.white : Colors.white,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                              const EditDoctorProfileScreen(),
                            ),
                          ).then((_) => _loadProfile());
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Color(0xFF13a4ec),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.edit,
                              size: 16, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(doctorName,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                Text(specialization,
                    style: const TextStyle(color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 24),

            // Contact Info
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Contact Information',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  controller: emailController,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF1a2a33)
                        : const Color(0xFFE7EFF3),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Weekly Availability Section
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Weekly Availability',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (isAvailabilityLoading)
                  const Center(child: CircularProgressIndicator())
                else
                  WeeklyAvailabilityEditor(
                    initialSchedule: weeklyAvailability,
                    onSave: _saveAvailability,
                  ),
              ],
            ),
            const SizedBox(height: 24),

            // General Working Hours
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('General Working Hours',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedHours,
                  items: const [
                    DropdownMenuItem(
                        value: '09:00 AM - 05:00 PM',
                        child: Text('09:00 AM - 05:00 PM')),
                    DropdownMenuItem(
                        value: '10:00 AM - 06:00 PM',
                        child: Text('10:00 AM - 06:00 PM')),
                    DropdownMenuItem(
                        value: 'Not Available',
                        child: Text('Not Available')),
                  ],
                  onChanged: (val) => setState(() => selectedHours = val!),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF1a2a33)
                        : const Color(0xFFE7EFF3),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Buttons
            Column(
              children: [
                ElevatedButton(
                  onPressed: _saveChanges,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF13a4ec),
                    padding: const EdgeInsets.symmetric(
                        vertical: 15, horizontal: 100),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Save Changes',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _showLogoutConfirmation, // Updated to show confirmation
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark
                        ? const Color(0xFF1a2a33)
                        : const Color(0xFFE7EFF3),
                    foregroundColor:
                    isDark ? Colors.white : Colors.black,
                    padding: const EdgeInsets.symmetric(
                        vertical: 15, horizontal: 125),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Logout',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _showDeleteAccountConfirmation, // Updated to show confirmation
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFE53E3E),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Delete Account',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}