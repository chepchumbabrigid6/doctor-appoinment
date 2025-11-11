import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PatientProfileScreen extends StatefulWidget {
  const PatientProfileScreen({super.key});

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  String? get userId => FirebaseAuth.instance.currentUser?.uid;
  String fullName = '';
  String email = '';
  String phone = '';
  String imageUrl = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final currentUserId = userId;
    if (currentUserId == null) return;

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(currentUserId).get();
      final data = doc.data();
      if (data != null && mounted) {
        setState(() {
          fullName = data['fullName'] ?? '';
          email = data['email'] ?? '';
          phone = data['phone'] ?? '';
          imageUrl = data['profileImage'] ?? '';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading profile: $e')),
        );
      }
    }
  }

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error during logout: $e')),
      );
    }
  }

  Future<void> _deleteAccount() async {
    final currentUserId = userId;
    if (currentUserId == null) return;

    try {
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
      await FirebaseFirestore.instance.collection('patients').doc(currentUserId).delete();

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

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting account: $e')),
      );
    }
  }

  ImageProvider? _getProfileImage() {
    if (imageUrl.isEmpty) return null;
    try {
      final uri = Uri.parse(imageUrl);
      if (uri.scheme == 'http' || uri.scheme == 'https') {
        return NetworkImage(imageUrl);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Widget? _buildProfileImageFallback() {
    if (_getProfileImage() == null) {
      return const Icon(Icons.person, size: 40, color: Colors.white);
    }
    return null;
  }

  Widget _infoTile(String label, String value) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600])),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        ],
      ),
    );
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
        title: const Text('Profile'),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF101c22) : const Color(0xFFF6F7F8),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Image + Name
            Column(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundImage: _getProfileImage(),
                  child: _buildProfileImageFallback(),
                ),
                const SizedBox(height: 12),
                Text(fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const Text('Patient', style: TextStyle(color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 24),

            // Contact Info
            Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1e293b) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
              ),
              child: Column(
                children: [
                  _infoTile('Full Name', fullName),
                  const Divider(),
                  _infoTile('Email Address', email),
                  const Divider(),
                  _infoTile('Phone Number', phone),
                ],
              ),
            ),
            const SizedBox(height: 44),

            // Actions
            Column(
              children: [
                ElevatedButton.icon(
                  onPressed: _showLogoutConfirmation,
                  icon: const Icon(Icons.logout),
                  label: const Text('Logout'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    foregroundColor: isDark ? Colors.white : Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 120),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 32),
                TextButton.icon(
                  onPressed: _showDeleteAccountConfirmation,
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: const Text('Delete Account', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}