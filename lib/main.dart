import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

// Welcome & Auth Screens
import 'package:patadaktari/screens/welcome_screen.dart';
import 'package:patadaktari/screens/authentication/login_screen.dart';
import 'package:patadaktari/screens/authentication/signup_screen.dart';

// Doctor Screens
import 'package:patadaktari/screens/doctor/complete_doctor_profile_screen.dart';
import 'package:patadaktari/screens/doctor/doctor_navigation_shell.dart';
import 'package:patadaktari/screens/doctor/edit_doctor_profile_screen.dart';

// Patient Screens
import 'package:patadaktari/screens/patient/patient_navigation_shell.dart';
import 'package:patadaktari/screens/patient/patient_doctor_profile_screen.dart';
import 'package:patadaktari/screens/patient/appointment_booking_screen.dart';
import 'package:patadaktari/screens/patient/patient_notifications_screen.dart';

// Notification Service
import 'package:patadaktari/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await NotificationService.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Doctor Appointment App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF13a4ec)),
        fontFamily: 'Inter',
      ),
      initialRoute: '/',
      routes: {
        // Welcome & Auth
        '/': (context) => const WelcomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignUpScreen(),

        // Doctor Module (Shell-based tabs)
        '/completeProfile': (context) => const CompleteDoctorProfileScreen(),
        '/doctorDashboard': (context) => const DoctorShell(initialIndex: 0),
        '/doctorRequests': (context) => const DoctorShell(initialIndex: 1),
        '/doctorPatients': (context) => const DoctorShell(initialIndex: 2),
        '/doctorProfile': (context) => const DoctorShell(initialIndex: 3),
        '/editDoctorProfile': (context) => const EditDoctorProfileScreen(),

        // Patient Module (Shell-based tabs)
        '/patientDashboard': (context) => const PatientShell(initialIndex: 0),
        '/patientNearbyDoctors': (context) => const PatientShell(initialIndex: 1),
        '/patientHistory': (context) => const PatientShell(initialIndex: 2),
        '/patientProfile': (context) => const PatientShell(initialIndex: 3),
        '/patientNotifications': (context) => const PatientNotificationsScreen(),

        // Dynamic Routes with Arguments
        '/patientDoctorProfile': (context) {
          final doctorId = ModalRoute.of(context)?.settings.arguments as String;
          return PatientDoctorProfileScreen(doctorId: doctorId);
        },
        '/appointmentBooking': (context) {
          final doctorId = ModalRoute.of(context)?.settings.arguments as String;
          return AppointmentBookingScreen(doctorId: doctorId);
        },
      },
    );
  }
}
