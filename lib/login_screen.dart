import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/dashboard_screen.dart';
import 'package:flutter_application_1/services/notification_service.dart';
import 'sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _employeeCodeController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  // Premium Enterprise Colors
  final Color primaryBlue = const Color(0xFF0D47A1);
  final Color bgGray = const Color(0xFFF8FAFC);
  final Color textDark = const Color(0xFF1E293B);

  // ================================
  // LOGIC (Untouched)
  // ================================

  Future<void> _login() async {
    setState(() => _isLoading = true);

    final employeeCode = _employeeCodeController.text.trim();
    final password = _passwordController.text;

    if (employeeCode.isEmpty || password.isEmpty) {
      _showSnackBar('Please enter your employee code and password',
          isError: true);
      setState(() => _isLoading = false);
      return;
    }

    try {
      final loginResponse = await SyncService().login(employeeCode, password);

      if (loginResponse['success'] == true) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('isLoggedIn', true);
        await prefs.setString('employeeCode', employeeCode);
        await prefs.setString('role', loginResponse['role']);
        await prefs.setString('username', loginResponse['username']);

        // ===== Add this FCM token saving logic =====
        try {
          // Request FCM permission and get token
          await NotificationService.initialize();
          String? fcmToken = await FirebaseMessaging.instance.getToken();

          if (fcmToken != null) {
            // Save in Firebase Realtime Database under this user
            final dbRef = FirebaseDatabase.instance
                .ref()
                .child('users')
                .child(employeeCode);
            await dbRef.child('fcmToken').set(fcmToken);

            print('FCM token saved for $employeeCode: $fcmToken');
          }
        } catch (e) {
          print('Error saving FCM token: $e');
        }

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => DashboardScreen(
                employeeCode: employeeCode,
                username: loginResponse['username'],
                role: loginResponse['role'],
              ),
            ),
          );
        }
      } else {
        _showSnackBar(loginResponse['message'], isError: true);
      }
    } catch (e) {
      _showSnackBar('Connection error. Please try again.', isError: true);
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(message, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ================================
  // ENTERPRISE UI
  // ================================

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: bgGray,
      body: Stack(
        children: [
          // 1. Deep Blue Corporate Hero Header
          Container(
            height: size.height * 0.45,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [primaryBlue, const Color(0xFF1E88E5)],
              ),
            ),
          ),

          // 2. Scrollable Login Content
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(height: size.height * 0.05),

                  // Company Branding Header
                  Center(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10))
                            ],
                          ),
                          child: Image.asset(
                            'assets/logo.png', // Ensure this exists in pubspec.yaml
                            height: 60,
                            width: 60,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Welcome Back',
                          style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: -0.5),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Sign in to your employee portal',
                          style: TextStyle(
                              fontSize: 16,
                              color: Colors.white.withOpacity(0.8),
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: size.height * 0.06),

                  // The Overlapping White Login Card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blueGrey.withOpacity(0.1),
                            blurRadius: 30,
                            offset: const Offset(0, 15),
                          )
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Secure Login",
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: textDark),
                          ),
                          const SizedBox(height: 24),

                          // Employee Code Field
                          _buildInputField(
                            controller: _employeeCodeController,
                            label: 'Employee Code',
                            icon: Icons.badge_rounded, // Premium rounded icon
                          ),
                          const SizedBox(height: 20),

                          // Password Field
                          _buildInputField(
                            controller: _passwordController,
                            label: 'Password',
                            icon: Icons.lock_outline_rounded,
                            isPassword: true,
                          ),

                          // Subtle "Forgot Password" UI touch (Standard in enterprise apps)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                _showSnackBar(
                                    "Please contact your IT administrator.");
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: primaryBlue,
                                padding: const EdgeInsets.symmetric(
                                    vertical: 16, horizontal: 8),
                              ),
                              child: const Text("Forgot Password?",
                                  style:
                                      TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),

                          const SizedBox(height: 8),

                          // Login Button
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryBlue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16)),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      height: 24,
                                      width: 24,
                                      child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.5),
                                    )
                                  : const Text(
                                      'Sign In',
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Footer branding
                  Text(
                    "Powered by SoftwareEngineerz",
                    style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13,
                        fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================================
  // PREMIUM INPUT WIDGET
  // ================================

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.blueGrey.shade600),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword,
          style: TextStyle(
              color: textDark, fontSize: 16, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.grey.shade50, // Very soft grey for modern look
            hintText: 'Enter your $label',
            hintStyle: TextStyle(
                color: Colors.grey.shade400,
                fontSize: 15,
                fontWeight: FontWeight.normal),
            prefixIcon: Icon(icon, color: Colors.blueGrey.shade400, size: 22),
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey.shade200, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: primaryBlue, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}
