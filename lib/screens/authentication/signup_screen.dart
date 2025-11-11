// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  String role = 'patient';
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final specializationController = TextEditingController();

  // Validation variables
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;

  // Validation methods
  String? _validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your full name';
    }

    final trimmedValue = value.trim();
    if (trimmedValue.isEmpty) {
      return 'Please enter your full name';
    }
    if (trimmedValue.length < 2) {
      return 'Name must be at least 2 characters long';
    }
    if (trimmedValue.length > 50) {
      return 'Name must be less than 50 characters';
    }
    if (!RegExp(r"^[a-zA-Z]+(?:[\s.'-][a-zA-Z]+)*$").hasMatch(trimmedValue)) {
      return 'Please enter a valid name (letters, spaces, apostrophes, and hyphens only)';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your phone number';
    }

    final trimmedValue = value.trim();
    if (trimmedValue.isEmpty) {
      return 'Please enter your phone number';
    }

    // Remove any non-digit characters except +
    final cleanedPhone = trimmedValue.replaceAll(RegExp(r'[^\d+]'), '');

    // Validate Kenyan phone number format (+254XXXXXXXXX or 0XXXXXXXXX)
    final kenyanPhoneRegex = RegExp(r'^(\+254|0)[17]\d{8}$');
    if (!kenyanPhoneRegex.hasMatch(cleanedPhone)) {
      return 'Please enter a valid Kenyan phone number\n(e.g., +254712345678 or 0712345678)';
    }

    // Validate phone number length
    final digitsOnly = cleanedPhone.replaceAll(RegExp(r'[^\d]'), '');
    if (digitsOnly.length != 12 && digitsOnly.length != 10) {
      return 'Phone number must be 10 digits (starting with 0) or 12 digits (starting with +254)';
    }

    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your email address';
    }

    final trimmedValue = value.trim();
    if (trimmedValue.isEmpty) {
      return 'Please enter your email address';
    }

    final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
    );

    if (!emailRegex.hasMatch(trimmedValue)) {
      return 'Please enter a valid email address (e.g., user@example.com)';
    }

    if (trimmedValue.length > 254) {
      return 'Email address is too long';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }

    if (value.length < 8) {
      return 'Password must be at least 8 characters long';
    }

    if (value.length > 128) {
      return 'Password is too long';
    }

    // Check for at least one uppercase letter
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Password must contain at least one uppercase letter';
    }

    // Check for at least one lowercase letter
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Password must contain at least one lowercase letter';
    }

    // Check for at least one digit
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Password must contain at least one number';
    }

    // Check for at least one special character
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) {
      return 'Password must contain at least one special character (!@#\$%^&*(), etc.)';
    }

    // Check for common weak patterns
    if (RegExp(r'(.)\1{2,}').hasMatch(value)) {
      return 'Password contains repeating characters';
    }

    if (RegExp(r'(123|abc|password|admin)').hasMatch(value.toLowerCase())) {
      return 'Password is too common or weak';
    }

    return null;
  }

  String? _validateSpecialization(String? value) {
    if (role == 'doctor') {
      if (value == null || value.isEmpty) {
        return 'Please enter your specialization';
      }

      final trimmedValue = value.trim();
      if (trimmedValue.isEmpty) {
        return 'Please enter your specialization';
      }

      if (trimmedValue.length < 3) {
        return 'Specialization must be at least 3 characters long';
      }

      if (trimmedValue.length > 50) {
        return 'Specialization must be less than 50 characters';
      }

      if (!RegExp(r'^[a-zA-Z\s\-&,]+$').hasMatch(trimmedValue)) {
        return 'Specialization can only contain letters, spaces, hyphens, commas, and ampersands';
      }
    }
    return null;
  }

  // Format phone number consistently
  String _formatPhoneNumber(String phone) {
    String formattedPhone = phone.trim();
    final digitsOnly = formattedPhone.replaceAll(RegExp(r'[^\d]'), '');

    if (digitsOnly.startsWith('0') && digitsOnly.length == 10) {
      formattedPhone = '+254${digitsOnly.substring(1)}';
    } else if (digitsOnly.length == 9) {
      formattedPhone = '+254$digitsOnly';
    } else if (!formattedPhone.startsWith('+254') && digitsOnly.length == 12) {
      formattedPhone = '+$digitsOnly';
    }

    return formattedPhone;
  }

  // Check if email already exists in Firestore
  Future<bool> _isEmailUnique(String email) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email.trim().toLowerCase())
          .limit(1)
          .get();

      return querySnapshot.docs.isEmpty;
    } catch (e) {
      // If we can't check uniqueness, assume it's unique to avoid blocking registration
      return true;
    }
  }

  Future<void> _signUp() async {
    // Validate all fields
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Additional email uniqueness check
    final email = emailController.text.trim();
    final isUnique = await _isEmailUnique(email);
    if (!isUnique) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('This email is already registered. Please use a different email or sign in.'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Validate email format again before Firebase call
      final password = passwordController.text;

      if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(email)) {
        throw FirebaseAuthException(
          code: 'invalid-email',
          message: 'The email address is badly formatted.',
        );
      }

      // Create user with email and password
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCredential.user!.uid;

      // Format phone number to consistent format
      final formattedPhone = _formatPhoneNumber(phoneController.text);

      // Base user data
      final userData = {
        'fullName': nameController.text.trim(),
        'phone': formattedPhone,
        'email': email.toLowerCase(),
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Save to users collection
      await _firestore.collection('users').doc(uid).set(userData);

      // Doctor-specific setup
      if (role == 'doctor') {
        final doctorData = {
          ...userData,
          'specialization': specializationController.text.trim(),
          'isProfileComplete': false,
          'isVerified': false,
          'rating': 0.0,
          'totalRatings': 0,
        };

        await _firestore.collection('doctors').doc(uid).set(doctorData);

        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/completeProfile');
      } else {
        // Patient-specific setup
        final patientData = {
          ...userData,
          'dateOfBirth': null,
          'gender': null,
          'emergencyContact': null,
        };

        await _firestore.collection('patients').doc(uid).set(patientData);

        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/patientDashboard');
      }

      // Show success message
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Account created successfully! Welcome, ${nameController.text.trim()}'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );

    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Sign-up failed. ';

      switch (e.code) {
        case 'email-already-in-use':
          errorMessage = 'This email is already registered. Please use a different email or sign in.';
          break;
        case 'invalid-email':
          errorMessage = 'The email address is invalid. Please check and try again.';
          break;
        case 'operation-not-allowed':
          errorMessage = 'Email/password accounts are not enabled. Please contact support.';
          break;
        case 'weak-password':
          errorMessage = 'The password is too weak. Please choose a stronger password with at least 8 characters including uppercase, lowercase, numbers, and special characters.';
          break;
        case 'network-request-failed':
          errorMessage = 'Network error. Please check your internet connection and try again.';
          break;
        case 'too-many-requests':
          errorMessage = 'Too many attempts. Please try again later.';
          break;
        default:
          errorMessage = 'An unexpected error occurred: ${e.message ?? 'Please try again.'}';
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign-up failed: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height - MediaQuery.of(context).padding.top,
            ),
            child: IntrinsicHeight(
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: _isLoading ? null : () => Navigator.pop(context),
                        ),
                        const Spacer(),
                        const Text(
                            'Sign Up',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
                        ),
                        const Spacer(),
                        const SizedBox(width: 24),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Role selection
                    const Text(
                        'Choose your role',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)
                    ),
                    const SizedBox(height: 8),
                    const Text('Select whether you are a patient or a doctor'),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: _isLoading ? null : () => setState(() => role = 'patient'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: role == 'patient' ? Colors.blue : Colors.grey,
                                  width: role == 'patient' ? 2 : 1,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                color: role == 'patient'
                                    ? Colors.blue.withOpacity(0.1)
                                    : (isDark ? const Color(0xFF1b2a33) : Colors.white),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.person,
                                    color: role == 'patient' ? Colors.blue : Colors.grey,
                                    size: 32,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Patient',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: GestureDetector(
                            onTap: _isLoading ? null : () => setState(() => role = 'doctor'),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: role == 'doctor' ? Colors.blue : Colors.grey,
                                  width: role == 'doctor' ? 2 : 1,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                color: role == 'doctor'
                                    ? Colors.blue.withOpacity(0.1)
                                    : (isDark ? const Color(0xFF1b2a33) : Colors.white),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.medical_services,
                                    color: role == 'doctor' ? Colors.blue : Colors.grey,
                                    size: 32,
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Doctor',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Form fields
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full Name *',
                        hintText: 'Enter your full name',
                        prefixIcon: Icon(Icons.person),
                      ),
                      validator: _validateName,
                      enabled: !_isLoading,
                      textInputAction: TextInputAction.next,
                      maxLength: 50,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number *',
                        hintText: 'e.g., +254712345678 or 0712345678',
                        prefixIcon: Icon(Icons.phone),
                      ),
                      keyboardType: TextInputType.phone,
                      validator: _validatePhone,
                      enabled: !_isLoading,
                      textInputAction: TextInputAction.next,
                    ),
                    if (role == 'doctor') ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: specializationController,
                        decoration: const InputDecoration(
                          labelText: 'Specialization *',
                          hintText: 'e.g., Cardiology, Pediatrics',
                          prefixIcon: Icon(Icons.work),
                        ),
                        validator: _validateSpecialization,
                        enabled: !_isLoading,
                        textInputAction: TextInputAction.next,
                        maxLength: 50,
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: emailController,
                      decoration: const InputDecoration(
                        labelText: 'Email *',
                        hintText: 'Enter your email address',
                        prefixIcon: Icon(Icons.email),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                      enabled: !_isLoading,
                      textInputAction: TextInputAction.next,
                      maxLength: 254,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password *',
                        hintText: 'Enter a strong password',
                        prefixIcon: const Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility : Icons.visibility_off,
                          ),
                          onPressed: _isLoading ? null : () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      validator: _validatePassword,
                      enabled: !_isLoading,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _signUp(),
                      maxLength: 128,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Password must contain:\n• 8+ characters\n• Uppercase & lowercase letters\n• Numbers\n• Special characters',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 32),

                    // Sign-up button
                    ElevatedButton(
                      onPressed: _isLoading ? null : _signUp,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF13a4ec),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                          : const Text(
                        'Create Account',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: TextButton(
                        onPressed: _isLoading ? null : () => Navigator.pushNamed(context, '/login'),
                        child: const Text('Already have an account? Sign In'),
                      ),
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    specializationController.dispose();
    super.dispose();
  }
}